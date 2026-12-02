import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../data/db/database.dart';
import '../../data/repositories/cassette_repository.dart';
import '../../data/repositories/memo_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../domain/models.dart';
import '../../domain/processing_progress.dart' as progress;
import '../providers/llm/summary_prompts.dart' show estimateTokens;
import '../audio/audio_transcoder.dart';
import '../providers/summarization_provider.dart';
import '../providers/speakers/local_speaker_analyzer.dart';
import '../providers/transcription_provider.dart';
import 'chinese_script.dart';

/// The §6.5 job types. The cassette overview is always rebuilt from *all*
/// memo digests (§6.7 revised 2026-07-08), so `recomputeCassetteSummary` and
/// `updateCassetteSummary` run the same code — it stays, like
/// `cleanupTranscript` (the retired §6.8 LLM cleanup stage, now routed
/// straight to the gist), only so job rows persisted by older builds keep
/// draining.
enum JobType {
  transcribe,
  cleanupTranscript,
  summarizeMemo,
  separateSpeakers,
  updateCassetteSummary,
  recomputeCassetteSummary,
  transcodeAudio;

  /// Enrichment stages whose failure marks the memo `failed` (§14).
  /// `transcodeAudio` deliberately stays out: a WAV that never becomes AAC
  /// is bigger, not broken — the memo plays either way, so its status must
  /// never suffer for a codec hiccup.
  bool get targetsMemo =>
      this == transcribe || this == cleanupTranscript || this == summarizeMemo;
}

enum CompletionStage { transcription, memoSummary }

class ProcessingCompletion {
  const ProcessingCompletion({required this.memoId, required this.stage});

  final String memoId;
  final CompletionStage stage;
}

/// §6.7 (revised 2026-07-28): only transcripts estimated *longer* than this
/// many tokens get a memo gist — anything shorter is its own summary, so the
/// LLM pass would only restate it (and burn battery). The cassette overview
/// reads the transcript directly for gistless memos. Counted in tokens, not
/// chars: 350 Han chars carry 2–3× the content of 350 Latin chars, so the
/// old 350-char gate was script-biased; 117 ≈ 350/3 keeps Latin behaviour.
const int gistTokenThreshold = 117;

/// Durable background pipeline (§6.5): jobs persist in the DB so they survive
/// restarts; ML concurrency is 1 to bound CPU/thermals/battery.
///
/// Providers are resolved through getters on every use so a Settings tier
/// switch takes effect without rebuilding the queue (rebuilding could let two
/// queues drain the same jobs).
class JobQueue {
  JobQueue(
    this._db,
    this._memos,
    this._cassettes,
    this._settings,
    this._transcription,
    this._summarization, {
    this._transcoder,
    this._speakers,
    this._retryDelayUnit = const Duration(seconds: 1),
    this._systemZhScript = _defaultZhScript,
  });

  final AppDatabase _db;
  final MemoRepository _memos;
  final CassetteRepository _cassettes;
  final SettingsRepository _settings;
  final TranscriptionProvider Function() _transcription;
  final SummarizationProvider Function() _summarization;
  final SpeakerAnalyzer? _speakers;

  /// §6.4: encodes finished WAV captures to the archival AAC. Null (tests
  /// that predate it) keeps transcode jobs parked in the queue.
  final AudioTranscoder Function()? _transcoder;

  /// D8 amendment: the script an auto-detected `zh` memo is stored in —
  /// production wires the system locale; tests inject.
  final String Function() _systemZhScript;

  static String _defaultZhScript() => 'Hans';

  /// Backoff = attempts × this; tests inject zero.
  final Duration _retryDelayUnit;
  final _uuid = const Uuid();

  /// In-flight cancellation handles, by memo id (§14 delete-during-processing).
  final Map<String, CancelToken> _active = {};
  final _completions = StreamController<ProcessingCompletion>.broadcast();
  final _progress = StreamController<progress.ProcessingProgress>.broadcast();

  /// Successful per-memo processing stages, used for best-effort OS notices.
  Stream<ProcessingCompletion> get completions => _completions.stream;

  /// Real stage updates for active memo work. Null fraction means the engine
  /// cannot measure the remaining work and the UI should show indeterminate.
  Stream<progress.ProcessingProgress> get progressUpdates => _progress.stream;

  Future<void>? _draining;
  bool _recoveredOrphans = false;
  static const _maxAttempts = 5;

  /// Enqueued on record-stop (D7).
  Future<void> enqueueTranscription(String memoId) async {
    await _insertJob(JobType.transcribe, memoId);
    unawaited(drain());
  }

  /// Enqueued on record-stop, after the transcription (§6.4): the WAV
  /// capture becomes the archival AAC in the background — the memo plays
  /// either form, so nothing waits on this.
  Future<void> enqueueTranscode(String memoId) async {
    await _insertJob(JobType.transcodeAudio, memoId);
    unawaited(drain());
  }

  Future<void> enqueueSpeakerSeparation(String memoId) async {
    if (!(_speakers?.ready ?? false)) return;
    await _db.transaction(() async {
      final row = await _memoRow(memoId);
      if (row?.transcript == null ||
          row?.status == MemoStatus.transcribing.name) {
        return;
      }
      final active =
          await (_db.select(_db.jobs)..where(
                (j) =>
                    j.targetId.equals(memoId) &
                    j.type.equals(JobType.separateSpeakers.name) &
                    j.status.isIn(['queued', 'running']),
              ))
              .get();
      if (active.isEmpty) await _insertJob(JobType.separateSpeakers, memoId);
    });
    unawaited(drain());
  }

  Future<void> renameSpeaker(String memoId, int id, String name) async {
    await _db.transaction(() async {
      final row = await _memoRow(memoId);
      if (row == null || row.status == MemoStatus.transcribing.name) return;
      final source = _decodeTranscript(row.transcript);
      if (source == null ||
          !source.segments.any((segment) => segment.speaker == id)) {
        return;
      }
      final updated = source.withSpeakerName(id, name);
      if (updated.speakerNames[id] == source.speakerNames[id]) return;
      await _storeSpeakerTranscript(row, updated);
    });
    unawaited(drain());
  }

  /// Failed memo → back on the queue at the right stage (§14 retry
  /// affordance): no transcript yet → transcribe again, otherwise only the
  /// summarization is redone.
  Future<void> retryEnrichment(String memoId) async {
    await _db.transaction(() async {
      final row = await _memoRow(memoId);
      if (row == null) return;
      final failedTranscription =
          await (_db.select(_db.jobs)
                ..where(
                  (j) =>
                      j.targetId.equals(memoId) &
                      j.type.equals(JobType.transcribe.name) &
                      j.status.equals('failed'),
                )
                ..limit(1))
              .getSingleOrNull();
      await _deleteFailedJobs(memoId);
      if (row.transcript == null || failedTranscription != null) {
        await _memos.updateStatus(memoId, MemoStatus.stored);
        await _insertJob(JobType.transcribe, memoId);
      } else {
        await _memos.updateStatus(memoId, MemoStatus.transcribed);
        await _insertJob(JobType.summarizeMemo, memoId);
      }
    });
    unawaited(drain());
  }

  /// Manual transcript edit (§6.9): the corrected text replaces the engine's
  /// take and re-enters the pipeline at the summary stage — the old gist
  /// described the old words, so it is cleared rather than left to lie. Long
  /// transcripts queue a fresh gist (which schedules the overview rebuild
  /// itself); short ones are their own summary (§6.7), so only the overview
  /// needs refreshing. The memo's queued jobs are dropped first — they would
  /// re-derive stale artifacts from the replaced text.
  Future<void> applyTranscriptEdit(String memoId, Transcript transcript) async {
    final row = await _memoRow(memoId);
    if (row == null) return; // deleted meanwhile (§14)
    await cancelJobsFor(memoId);
    final wantsGist = _wantsGist(transcript);
    // Atomic pair, like retranscribe: a kill between the write and the
    // enqueue must not strand the memo without its follow-up job.
    await _db.transaction(() async {
      await _memos.setEditedTranscript(
        memoId,
        transcript,
        wantsGist ? MemoStatus.transcribed : MemoStatus.ready,
      );
      if (wantsGist) {
        await _insertJob(JobType.summarizeMemo, memoId);
      } else {
        await _enqueueCassetteUpdate(row.cassetteId);
      }
    });
    unawaited(drain());
  }

  /// Re-runs the whole enrichment pipeline for every memo on the cassette —
  /// the user installed a more capable model and wants the texts refreshed.
  /// In-flight and queued work is cancelled and fresh transcribe jobs are
  /// queued in tape order. Existing text survives until replacement succeeds.
  /// The overview follows for free: each new gist schedules the coalesced cassette update, and
  /// the old overview stays visible until it's replaced.
  Future<void> retranscribeCassette(String cassetteId) async {
    // A queued overview rebuild would see the wiped gists and blank the
    // summary early — drop it; the new gists schedule their own.
    await cancelJobsFor(cassetteId);
    for (final memo in await _memos.memosOf(cassetteId)) {
      await cancelJobsFor(memo.id);
      // Atomic pair: a kill between the status change and enqueue would strand
      // the memo at `stored` with no job and no §14 retry affordance.
      await _db.transaction(() async {
        await _deleteFailedJobs(memo.id);
        await _memos.updateStatus(memo.id, MemoStatus.stored);
        await _insertJob(JobType.transcribe, memo.id);
      });
    }
    unawaited(drain());
  }

  /// Cancels queued *and in-flight* work for a cassette about to be deleted
  /// (§14): every memo's jobs plus the cassette-level summary jobs. Without
  /// this an in-flight transcription keeps burning CPU for minutes after the
  /// delete, then retries its decode against the removed audio file.
  Future<void> cancelCassetteJobs(String cassetteId) async {
    for (final memo in await _memos.memosOf(cassetteId)) {
      await cancelJobsFor(memo.id);
    }
    await cancelJobsFor(cassetteId);
  }

  /// Cancels pending *and in-flight* work for a deleted memo (§14).
  Future<void> cancelJobsFor(String targetId) async {
    _active[targetId]?.cancel();
    await (_db.delete(_db.jobs)..where(
          (j) => j.targetId.equals(targetId) & j.status.equals('queued'),
        ))
        .go();
  }

  Future<void> _deleteFailedJobs(String targetId) =>
      (_db.delete(_db.jobs)..where(
            (j) => j.targetId.equals(targetId) & j.status.equals('failed'),
          ))
          .go();

  /// Call after a memo's row is gone: if its gist — or, for gistless memos,
  /// its transcript (§6.7) — was part of the cassette summary, schedule the
  /// rebuild (§14 "cassette summary is scheduled to update").
  Future<void> onMemoDeleted(Memo memo) async {
    final contributed =
        memo.memoSummary != null || !(memo.transcript?.isEmpty ?? true);
    if (!contributed) return;
    await _enqueueCassetteUpdate(memo.cassetteId);
    unawaited(drain());
  }

  /// Processes queued jobs sequentially. Called on app start (resume after
  /// restart), after every enqueue, when a model finishes downloading, and
  /// when summaries are re-enabled. Awaiting joins the drain already in
  /// flight, if any.
  Future<void> drain() =>
      _draining ??= _drainLoop().whenComplete(() => _draining = null);

  Future<void> _drainLoop() async {
    if (!_recoveredOrphans) {
      await _recoverOrphans();
      await _reconcileStrandedMemos();
      await _reconcileStrandedWavs();
      // Done rows written by pre-pruning builds are pure archaeology —
      // completed jobs are deleted outright now (see _run), so sweep the
      // legacy ones too instead of scanning them on every drain forever.
      await (_db.delete(_db.jobs)..where((j) => j.status.equals('done'))).go();
      _recoveredOrphans = true;
    }
    while (true) {
      // Enrichment waits for a provisioned model (§14) — and summarization
      // additionally for the summaries switch (the model picker's "No
      // summaries" row); blocked jobs stay queued. Re-checked every
      // iteration: models/settings can change mid-drain.
      final settings = await _settings.get();
      final llmReady =
          await _summarization().modelStatus() == ModelStatus.ready;
      final runnable = <String>[];
      if (await _transcription().modelStatus() == ModelStatus.ready) {
        runnable.add(JobType.transcribe.name);
      }
      // Legacy cleanup rows only hand over to the gist — no LLM involved,
      // so they are always runnable.
      runnable.add(JobType.cleanupTranscript.name);
      runnable.add(JobType.separateSpeakers.name);
      // Transcoding needs no model, only a wired platform encoder.
      if (_transcoder != null) runnable.add(JobType.transcodeAudio.name);
      if (settings.summariesEnabled && llmReady) {
        runnable.addAll([
          JobType.summarizeMemo.name,
          JobType.updateCassetteSummary.name,
          JobType.recomputeCassetteSummary.name,
        ]);
      }

      final job =
          await (_db.select(_db.jobs)
                ..where(
                  (j) => j.status.equals('queued') & j.type.isIn(runnable),
                )
                ..orderBy([(j) => OrderingTerm.asc(j.createdAt)])
                ..limit(1))
              .getSingleOrNull();
      if (job == null) return;
      await _run(job);
    }
  }

  Future<void> _run(JobRow job) async {
    final type = JobType.values.byName(job.type);
    await _setJob(job.id, 'running', attempts: job.attempts + 1);
    try {
      switch (type) {
        case JobType.transcribe:
          await _transcribe(job.targetId);
        case JobType.cleanupTranscript:
          await _legacyCleanupPassthrough(job.targetId);
        case JobType.summarizeMemo:
          await _summarizeMemo(job.targetId);
        case JobType.separateSpeakers:
          await _separateSpeakers(job.targetId);
        case JobType.updateCassetteSummary:
        case JobType.recomputeCassetteSummary:
          await _updateCassetteSummary(job.targetId);
        case JobType.transcodeAudio:
          await _transcodeAudio(job.targetId);
      }
      // Completed jobs are deleted, not archived: nothing reads them back,
      // and years of use would otherwise leave thousands of dead rows under
      // every drain query (the jobs table has no index on status).
      await (_db.delete(_db.jobs)..where((j) => j.id.equals(job.id))).go();
    } on TranscriptionCancelled {
      _finishProgress(job.targetId);
      // Memo deleted while transcribing — the job is moot, not failed.
      await (_db.delete(_db.jobs)..where((j) => j.id.equals(job.id))).go();
    } catch (error, stackTrace) {
      // Keep the durable queue resilient, but leave a local-only breadcrumb
      // in debug builds so device failures can be diagnosed. Avoid logging
      // paths, transcript text, or other exception payloads that may contain
      // user data.
      if (kDebugMode) {
        final safeError = error.toString().replaceAll(
          RegExp(r'/(?:data|storage|Users|private|tmp)/[^\s,;)}]+'),
          '<local-path>',
        );
        debugPrint('Job ${type.name} failed: $safeError');
        debugPrint(stackTrace.toString().split('\n').take(8).join('\n'));
      }
      _finishProgress(job.targetId);
      final attempts = job.attempts + 1;
      final permanent = attempts >= _maxAttempts;
      await _setJob(
        job.id,
        permanent ? 'failed' : 'queued',
        attempts: attempts,
      );
      if (permanent) {
        // Memo stays playable; a retry affordance is offered (§14). Cassette
        // jobs leave no failed memo — their digests stay unfolded and ride
        // along with the next successful update.
        if (type.targetsMemo) {
          await _memos.updateStatus(job.targetId, MemoStatus.failed);
        }
      } else {
        // The requeued job may park behind a closed drain gate (model
        // deleted, tier switched to a not-yet-downloaded one) — reset the
        // memo to its honest waiting status so the "transcribing…" shimmer
        // never outlives the stage that showed it; the rerun re-asserts it.
        if (type.targetsMemo) {
          await _resetToWaiting(
            job.targetId,
            transcription: type == JobType.transcribe,
          );
        }
        // Brief backoff so transient failures don't hot-loop (§6.5).
        await Future<void>.delayed(_retryDelayUnit * attempts);
      }
    }
  }

  void _finishProgress(String targetId) => _progress.add(
    progress.ProcessingProgress(
      targetId: targetId,
      stage: progress.ProcessingStage.finished,
    ),
  );

  /// Puts a memo back to the waiting status its enrichment stage starts
  /// from — `stored` before a transcript exists, `transcribed` after.
  Future<void> _resetToWaiting(
    String memoId, {
    bool transcription = false,
  }) async {
    final row = await _memoRow(memoId);
    if (row == null) return; // deleted meanwhile (§14)
    await _memos.updateStatus(
      memoId,
      transcription || row.transcript == null
          ? MemoStatus.stored
          : MemoStatus.transcribed,
    );
  }

  /// A job stays 'running' in the DB for the length of its stage — if the
  /// process dies meanwhile (Android freely kills backgrounded apps, and
  /// transcription is minutes of heavy CPU with no foreground service), the
  /// row is orphaned: the drain only picks 'queued', so the job would never
  /// run again and its memo would show "transcribing…" forever. Once per
  /// process, before the first drain, every 'running' row is therefore a
  /// leftover of a dead run (ML concurrency is 1 and this instance hasn't
  /// started anything yet): requeue it and put its memo back to the honest
  /// waiting status — the stage re-asserts the in-flight one when it reruns.
  /// The interrupted run already counted its attempt, so an input that kills
  /// the engine natively exhausts [_maxAttempts] across launches instead of
  /// crash-looping the app forever.
  Future<void> _recoverOrphans() async {
    final orphans = await (_db.select(
      _db.jobs,
    )..where((j) => j.status.equals('running'))).get();
    for (final job in orphans) {
      final permanent = job.attempts >= _maxAttempts;
      await _setJob(job.id, permanent ? 'failed' : 'queued');
      if (!JobType.values.byName(job.type).targetsMemo) continue;
      if (permanent) {
        await _memos.updateStatus(job.targetId, MemoStatus.failed);
      } else {
        await _resetToWaiting(
          job.targetId,
          transcription: job.type == JobType.transcribe.name,
        );
      }
    }
  }

  /// The other way an enrichment chain breaks (§6.5): a memo stranded in a
  /// waiting/in-flight status with *no* job at all — the process died
  /// between the memo insert and its enqueue (record stop, import), or
  /// between a wipe and its re-enqueue (pre-transaction retranscribe).
  /// Nothing would ever pick it up: it renders as "queued for
  /// transcription" forever and, not being `failed`, offers no retry.
  /// Re-enter the pipeline at the right stage, like [retryEnrichment].
  Future<void> _reconcileStrandedMemos() async {
    final live =
        await (_db.select(_db.jobs)..where(
              (j) =>
                  j.status.isIn(['queued', 'running']) &
                  j.type.isIn([
                    JobType.transcribe.name,
                    JobType.cleanupTranscript.name,
                    JobType.summarizeMemo.name,
                    JobType.separateSpeakers.name,
                  ]),
            ))
            .get();
    final covered = {for (final job in live) job.targetId};
    final rows =
        await (_db.select(_db.memos)..where(
              (m) => m.status.isIn([
                MemoStatus.stored.name,
                MemoStatus.transcribing.name,
                MemoStatus.transcribed.name,
                MemoStatus.summarizing.name,
              ]),
            ))
            .get();
    for (final row in rows) {
      if (covered.contains(row.id)) continue;
      if (row.transcript == null ||
          row.status == MemoStatus.stored.name ||
          row.status == MemoStatus.transcribing.name) {
        await _memos.updateStatus(row.id, MemoStatus.stored);
        await _insertJob(JobType.transcribe, row.id);
      } else {
        await _memos.updateStatus(row.id, MemoStatus.transcribed);
        await _insertJob(JobType.summarizeMemo, row.id);
      }
    }
  }

  /// A memo still on its WAV capture with no transcode row anywhere — the
  /// process died between the memo insert and the enqueue, or the row was
  /// recovered by an older build. One fresh job puts it back on track;
  /// `failed` rows count as covered so a permanently hopeless encode doesn't
  /// re-enter on every launch (the WAV plays fine as it is).
  Future<void> _reconcileStrandedWavs() async {
    if (_transcoder == null) return;
    final covered = {
      for (final job in await (_db.select(
        _db.jobs,
      )..where((j) => j.type.equals(JobType.transcodeAudio.name))).get())
        job.targetId,
    };
    final rows = await (_db.select(
      _db.memos,
    )..where((m) => m.filePath.like('%.wav'))).get();
    for (final row in rows) {
      if (covered.contains(row.id)) continue;
      await _insertJob(JobType.transcodeAudio, row.id);
    }
  }

  /// §6.4: WAV capture → archival AAC, then the memo row is swapped over
  /// and the WAV deleted. Idempotent and self-cancelling: a memo already on
  /// AAC, gone, or missing its audio simply completes the job.
  Future<void> _transcodeAudio(String memoId) async {
    final row = await _memoRow(memoId);
    if (row == null) return; // deleted meanwhile (§14)
    final wavPath = row.filePath;
    if (!wavPath.endsWith('.wav')) return; // already archival
    if (!File(wavPath).existsSync()) return; // missing audio (§14)

    final outPath = '${wavPath.substring(0, wavPath.length - 4)}.m4a';
    await _transcoder!().transcode(wavPath, outPath);
    final out = File(outPath);
    if (!out.existsSync() || out.lengthSync() == 0) {
      throw StateError('transcode produced no output');
    }
    if (await _memoRow(memoId) == null) {
      // Deleted mid-encode — drop the output; the WAV went with the memo.
      try {
        out.deleteSync();
      } catch (_) {}
      return;
    }
    await _memos.updateFilePath(memoId, outPath);
    try {
      File(wavPath).deleteSync();
    } catch (_) {
      // A busy/vanished WAV is orphan-sweep food, not a failure.
    }
  }

  Future<void> _transcribe(String memoId) async {
    final row = await _memoRow(memoId);
    if (row == null) return; // deleted meanwhile (§14)

    final cancel = CancelToken();
    _active[memoId] = cancel;
    try {
      await _memos.updateStatus(memoId, MemoStatus.transcribing);
      final settings = await _settings.get();
      final raw = await _transcription().transcribe(
        AudioRef(row.filePath),
        languageCode: settings.appLanguage,
        cancel: cancel,
        onProgress: (stage, fraction) => _progress.add(
          progress.ProcessingProgress(
            targetId: memoId,
            stage: stage,
            fraction: fraction,
          ),
        ),
      );
      if (cancel.isCancelled) throw const TranscriptionCancelled();
      // D8 amendment: Chinese transcripts are stored script-converted under
      // a script-qualified code (forced zh-Hans/zh-Hant, or the system
      // locale's script for an auto-detected zh); everything else is
      // untouched.
      final transcript = resolveChineseScript(
        raw,
        appLanguage: settings.appLanguage,
        systemZhScript: _systemZhScript,
      );

      await _db.transaction(() async {
        if (cancel.isCancelled) throw const TranscriptionCancelled();
        if (transcript.isEmpty) {
          // A silent memo changes the overview only if it replaces text
          // that the overview previously included (§14, §6.7).
          await _memos.setTranscript(memoId, transcript, MemoStatus.ready);
          if (row.memoSummary != null ||
              _transcriptText(row.transcript) != null) {
            await _enqueueCassetteUpdate(row.cassetteId);
          }
        } else if (settings.speakerDetectionEnabled &&
            (_speakers?.ready ?? false)) {
          // Persist the words before entering the native speaker engine.
          await _memos.setTranscript(
            memoId,
            transcript,
            _wantsGist(transcript) ? MemoStatus.transcribed : MemoStatus.ready,
          );
          await _insertJob(JobType.separateSpeakers, memoId);
        } else if (!_wantsGist(transcript)) {
          // Short transcript (§6.7): it is its own summary — the memo is done
          // without ever touching the LLM; only the overview job (which reads
          // the transcript directly) waits on the summarization gate.
          await _memos.setTranscript(memoId, transcript, MemoStatus.ready);
          await _enqueueCassetteUpdate(row.cassetteId);
        } else {
          await _memos.setTranscript(
            memoId,
            transcript,
            MemoStatus.transcribed,
          );
          // The gist job waits in the queue while its model is missing or
          // summaries are disabled — the drain gate holds it, never the memo.
          await _insertJob(JobType.summarizeMemo, memoId);
        }
      });
      _completions.add(
        ProcessingCompletion(
          memoId: memoId,
          stage: CompletionStage.transcription,
        ),
      );
      _progress.add(
        progress.ProcessingProgress(
          targetId: memoId,
          stage: progress.ProcessingStage.finished,
        ),
      );
    } catch (_) {
      if (cancel.isCancelled) throw const TranscriptionCancelled();
      rethrow;
    } finally {
      _active.remove(memoId);
    }
  }

  Future<void> _separateSpeakers(String memoId) async {
    final row = await _memoRow(memoId);
    if (row == null) return;
    final source = _decodeTranscript(row.transcript);
    if (source == null || source.isEmpty || source.hasSpeakerTurns) return;
    final analyzer = _speakers;
    final cancel = CancelToken();
    _active[memoId] = cancel;
    _progress.add(
      progress.ProcessingProgress(
        targetId: memoId,
        stage: progress.ProcessingStage.separatingSpeakers,
      ),
    );
    try {
      Transcript result;
      try {
        result = analyzer == null
            ? source.withSpeakerFailure()
            : await analyzer.separate(AudioRef(row.filePath), source, cancel);
      } catch (_) {
        if (cancel.isCancelled) throw const TranscriptionCancelled();
        result = source.withSpeakerFailure();
      }
      await _db.transaction(() async {
        final current = await _memoRow(memoId);
        if (cancel.isCancelled ||
            current == null ||
            current.transcript != row.transcript) {
          throw const TranscriptionCancelled();
        }
        if (result.speakerAnalysisFailed) {
          await _memos.setSpeakerAnalysisFailure(memoId, result);
          if (current.memoSummary == null) {
            await _enqueueSummaryFor(current, result);
          }
        } else {
          await _storeSpeakerTranscript(current, result);
        }
      });
    } finally {
      _finishProgress(memoId);
      _active.remove(memoId);
    }
  }

  Future<void> _storeSpeakerTranscript(MemoRow row, Transcript updated) async {
    await _memos.setEditedTranscript(
      row.id,
      updated,
      _wantsGist(updated) ? MemoStatus.transcribed : MemoStatus.ready,
    );
    await _enqueueSummaryFor(row, updated);
  }

  Future<void> _enqueueSummaryFor(MemoRow row, Transcript transcript) async {
    if (!_wantsGist(transcript)) {
      await _enqueueCassetteUpdate(row.cassetteId);
      return;
    }
    final queued =
        await (_db.select(_db.jobs)..where(
              (j) =>
                  j.targetId.equals(row.id) &
                  j.type.equals(JobType.summarizeMemo.name) &
                  j.status.equals('queued'),
            ))
            .get();
    if (queued.isEmpty) await _insertJob(JobType.summarizeMemo, row.id);
  }

  /// A cleanup row persisted by a pre-removal build (§6.8, retired
  /// 2026-07-13: the phase-0 bench showed LLM cleanup is accuracy-inert at
  /// ~1.2× the ASR's runtime): hand the memo to the gist stage unchanged.
  Future<void> _legacyCleanupPassthrough(String memoId) async {
    final row = await _memoRow(memoId);
    if (row == null || row.transcript == null) return;
    await _insertJob(JobType.summarizeMemo, memoId);
  }

  Future<void> _summarizeMemo(String memoId) async {
    final cancel = CancelToken();
    _active[memoId] = cancel;
    try {
      await _summarizeMemoWithCancel(memoId, cancel);
    } catch (_) {
      if (cancel.isCancelled) throw const TranscriptionCancelled();
      rethrow;
    } finally {
      _active.remove(memoId);
    }
  }

  Future<void> _summarizeMemoWithCancel(
    String memoId,
    CancelToken cancel,
  ) async {
    final row = await _memoRow(memoId);
    if (row == null) return; // deleted meanwhile (§14)
    final transcriptJson = row.transcript;
    if (transcriptJson == null) return; // can't happen; be safe

    final transcript = Transcript.fromJson(
      (jsonDecode(transcriptJson) as Map).cast<String, dynamic>(),
    );
    if (transcript.isEmpty) {
      // Nothing to summarize (§6.7) — reachable via retryEnrichment on a
      // silent memo; complete the enrichment instead of prompting the LLM.
      await _storeMemoSummary(row, cancel, null, updateCassette: false);
      return;
    }
    if (!_wantsGist(transcript)) {
      // Short transcript (§6.7) — reachable via retryEnrichment or a job
      // persisted by an older build: complete without the LLM; the overview
      // reads the transcript directly.
      await _storeMemoSummary(row, cancel, null);
      return;
    }
    await _memos.updateStatus(memoId, MemoStatus.summarizing);
    _progress.add(
      progress.ProcessingProgress(
        targetId: memoId,
        stage: progress.ProcessingStage.summarizing,
      ),
    );

    final language = await _languageFor(row.detectedLang);
    // matchChineseScript is belt-and-braces (D8): the prompt pins
    // Simplified/Traditional, but small models drift.
    final summary = matchChineseScript(
      (await _summarization().summarizeMemo(
        transcript,
        languageCode: language,
      )).trim(),
      language,
    );

    // An empty gist (model produced nothing usable) is recorded as "no
    // summary", not a failure — the memo is still fully enriched (§6.7).
    // The overview updates either way: gistless memos contribute their
    // transcript.
    await _storeMemoSummary(row, cancel, summary.isEmpty ? null : summary);
    _progress.add(
      progress.ProcessingProgress(
        targetId: memoId,
        stage: progress.ProcessingStage.finished,
      ),
    );
    if (summary.isNotEmpty) _notifySummaryCompletion(memoId);
  }

  Future<void> _storeMemoSummary(
    MemoRow source,
    CancelToken cancel,
    String? summary, {
    bool updateCassette = true,
  }) => _db.transaction(() async {
    final current = await _memoRow(source.id);
    if (cancel.isCancelled ||
        current == null ||
        current.transcript != source.transcript) {
      throw const TranscriptionCancelled();
    }
    await _memos.setMemoSummary(source.id, summary, MemoStatus.ready);
    if (updateCassette) await _enqueueCassetteUpdate(source.cassetteId);
  });

  void _notifySummaryCompletion(String memoId) => _completions.add(
    ProcessingCompletion(memoId: memoId, stage: CompletionStage.memoSummary),
  );

  /// §6.7: short transcripts are their own summary — no gist.
  bool _wantsGist(Transcript t) =>
      estimateTokens(t.plainText) > gistTokenThreshold;

  /// Rebuilds the overview from *all* memo digests, in tape order (§6.7
  /// revised): the gist where one exists, the (short) transcript itself
  /// where none does. Always faithful to the tape's current content —
  /// additions and deletions alike — at the cost of re-reading every
  /// digest (bounded by the prompt's char budget).
  Future<void> _updateCassetteSummary(String cassetteId) async {
    _progress.add(
      progress.ProcessingProgress(
        targetId: cassetteId,
        stage: progress.ProcessingStage.summarizing,
      ),
    );
    final cassette = await (_db.select(
      _db.cassettes,
    )..where((c) => c.id.equals(cassetteId))).getSingleOrNull();
    if (cassette == null) {
      _finishProgress(cassetteId);
      return; // deleted meanwhile (§14)
    }

    final rows =
        await (_db.select(_db.memos)
              ..where(
                (m) =>
                    m.cassetteId.equals(cassetteId) &
                    (m.memoSummary.isNotNull() | m.transcript.isNotNull()),
              )
              ..orderBy([
                (m) => OrderingTerm.asc(m.createdAt),
                (m) => OrderingTerm.asc(m.id),
              ]))
            .get();
    final contributing = <(MemoRow, String)>[
      for (final row in rows)
        if (row.memoSummary ?? _transcriptText(row.transcript) case final text?)
          (row, text), // silent memos yield null and drop out
    ];
    if (contributing.isEmpty) {
      // The last contributing memo was deleted — the overview no longer
      // describes anything; the (possibly user-set) label stays.
      await _cassettes.setSummary(cassetteId, null);
      _progress.add(
        progress.ProcessingProgress(
          targetId: cassetteId,
          stage: progress.ProcessingStage.finished,
        ),
      );
      return;
    }

    final (firstMemo, firstText) = contributing.first;
    final language = await _languageFor(firstMemo.detectedLang);
    // A structured summary already covers all sections of its recording.
    // With no other text on the tape it can serve as the overview directly.
    final reuseSummary =
        contributing.length == 1 &&
        (firstMemo.memoSummary?.contains('\n') ?? false);
    final summary = reuseSummary
        ? firstText
        : matchChineseScript(
            (await _summarization().updateCassetteSummary(
              previousSummary: null,
              newMemos: [
                for (final (row, text) in contributing)
                  MemoDigest(
                    memoSummary: text,
                    createdAt: DateTime.fromMillisecondsSinceEpoch(
                      row.createdAt,
                    ),
                  ),
              ],
              languageCode: language,
            )).trim(),
            language,
          );
    if (summary.isEmpty) return;

    await _cassettes.setSummary(cassetteId, summary);
    if (summary.isNotEmpty) {
      _notifySummaryCompletion(cassetteId);
    }
    _progress.add(
      progress.ProcessingProgress(
        targetId: cassetteId,
        stage: progress.ProcessingStage.finished,
      ),
    );

    // D10 (revised): a title is suggested only while the label is blank —
    // effectively once, with the first overview; after that the name stays
    // put until the user renames.
    if (cassette.label == null && !cassette.titleIsUserSet) {
      final title = matchChineseScript(
        (await _summarization().suggestTitle(
          summary,
          languageCode: language,
        )).trim(),
        language,
      );
      if (title.isNotEmpty) {
        await _cassettes.setSuggestedLabel(cassetteId, title);
      }
    }
  }

  /// The digest text of a gistless memo (§6.7): its short transcript,
  /// flattened to one line; null when the memo is silent.
  Transcript? _decodeTranscript(String? json) => json == null
      ? null
      : Transcript.fromJson((jsonDecode(json) as Map).cast<String, dynamic>());

  String? _transcriptText(String? transcriptJson) {
    final transcript = _decodeTranscript(transcriptJson);
    if (transcript == null || transcript.isEmpty) return null;
    return transcript.hasSpeakerTurns
        ? transcript.summaryInputText
        : transcript.plainText.replaceAll('\n', ' ');
  }

  /// D8: languages are per memo — an explicit Settings override wins (for
  /// speakers whisper keeps mis-detecting), otherwise the memo's own
  /// detection; 'en' only as the last resort.
  Future<String> _languageFor(String? detectedLang) async =>
      (await _settings.get()).appLanguage ?? detectedLang ?? 'en';

  /// Coalescing (§6.5 debounce): the rebuild reads the tape's state at run
  /// time, so one queued cassette job covers every gist (or deletion) that
  /// lands before it runs — bursts collapse into a single update.
  Future<void> _enqueueCassetteUpdate(String cassetteId) async {
    final queued =
        await (_db.select(_db.jobs)..where(
              (j) =>
                  j.targetId.equals(cassetteId) &
                  j.status.equals('queued') &
                  j.type.isIn([
                    JobType.updateCassetteSummary.name,
                    JobType.recomputeCassetteSummary.name,
                  ]),
            ))
            .get();
    if (queued.isNotEmpty) return;
    await _insertJob(JobType.updateCassetteSummary, cassetteId);
  }

  Future<MemoRow?> _memoRow(String memoId) => (_db.select(
    _db.memos,
  )..where((m) => m.id.equals(memoId))).getSingleOrNull();

  Future<void> _insertJob(JobType type, String targetId) => _db
      .into(_db.jobs)
      .insert(
        JobRow(
          id: _uuid.v4(),
          type: type.name,
          targetId: targetId,
          status: 'queued',
          attempts: 0,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );

  Future<void> _setJob(String id, String status, {int? attempts}) =>
      (_db.update(_db.jobs)..where((j) => j.id.equals(id))).write(
        JobsCompanion(
          status: Value(status),
          attempts: attempts == null ? const Value.absent() : Value(attempts),
        ),
      );
}
