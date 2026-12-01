import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, RenderParagraph;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:intl/intl.dart';

import '../../domain/models.dart';
import '../../domain/processing_progress.dart';
import '../../domain/palette.dart';
import '../../domain/script.dart';
import '../../domain/tape.dart';
import '../../l10n/l10n.dart';
import '../theme/tape_colors.dart';
import 'content_locale.dart';

/// The transcript of the whole tape (§5.3): memo boundaries as light dashed
/// dividers carrying "Memo N — date time" and the memo's gist; every word is
/// tappable to seek (§4.2); the word under the playhead carries a calm amber
/// wash (§10.3). Untranscribed regions show status instead of text.
class TranscriptView extends StatefulWidget {
  const TranscriptView({
    super.key,
    required this.tape,
    required this.colorSeed,
    required this.globalMs,
    required this.currentMemoIndex,
    required this.playing,
    this.seekCount = 0,
    this.modelReady = false,
    this.processing = const {},
    this.onSeekGlobalMs,
    this.onRetryMemo,
    this.onEditMemo,
    this.onSeparateSpeakers,
    this.onRenameSpeaker,
    this.onRenameMemo,
    this.onDeleteMemo,
  });

  final Tape tape;
  final int colorSeed;
  final int globalMs;
  final int currentMemoIndex;
  final bool playing;

  /// Bumps on every user seek (scrub, word tap, memo jump, ±15 s): the view
  /// scrolls so the highlighted word stays visible with some context (§5.3),
  /// while plain playback ticks never yank the scroll position.
  final int seekCount;

  /// Whether the transcription model is provisioned — decides what a
  /// still-untranscribed memo says while it waits (§14).
  final bool modelReady;
  final Map<String, ProcessingProgress> processing;
  final ValueChanged<int>? onSeekGlobalMs;

  /// Failed memo tapped → re-enqueue (§14 retry affordance).
  final ValueChanged<String>? onRetryMemo;

  /// Manual correction from the divider's memo menu, by ordinal index
  /// (§6.9) — offered for any memo that already has a transcript, even an
  /// empty "no speech" one (quiet speech the engine missed can be typed in).
  final ValueChanged<int>? onEditMemo;
  final ValueChanged<int>? onSeparateSpeakers;
  final void Function(int memoIndex, int speaker)? onRenameSpeaker;

  /// Renames a memo from its divider menu, by tape index.
  final ValueChanged<int>? onRenameMemo;

  /// Delete from the divider's memo menu, by ordinal index — same confirm
  /// flow as the timeline's long-press (§5.3).
  final ValueChanged<int>? onDeleteMemo;

  @override
  State<TranscriptView> createState() => _TranscriptViewState();
}

class _TranscriptViewState extends State<TranscriptView> {
  final _scrollController = ScrollController();
  final Map<String, GlobalKey> _memoKeys = {};
  final Map<String, GlobalKey<_MemoParagraphState>> _paragraphKeys = {};

  /// Invalidates queued follow passes once a newer seek supersedes them.
  int _followGeneration = 0;

  @override
  void didUpdateWidget(TranscriptView old) {
    super.didUpdateWidget(old);
    if (old.seekCount != widget.seekCount) {
      // The user navigated: keep the highlighted word in view.
      _scheduleFollowPlayhead();
    } else if (widget.playing &&
        old.currentMemoIndex != widget.currentMemoIndex) {
      // Orientation (§10.1): follow the tape into the current memo.
      _revealCurrentMemo();
    }
  }

  void _revealCurrentMemo() {
    if (widget.tape.isEmpty) return;
    final memo = widget.tape.memos[widget.currentMemoIndex];
    final targetContext = _memoKeys[memo.id]?.currentContext;
    if (targetContext == null) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    Scrollable.ensureVisible(
      targetContext,
      alignment: 0.2,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  /// The paragraphs restyle the highlight during this frame's rebuild —
  /// measure only after they have laid out.
  void _scheduleFollowPlayhead() {
    final generation = ++_followGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _followGeneration) {
        _followPlayhead(generation);
      }
    });
  }

  /// Scrolls just enough that the word under the playhead sits at least a
  /// context margin away from both viewport edges; already-comfortable
  /// positions don't move at all, so fine scrubs read as a steady page.
  void _followPlayhead(int generation, {int attempt = 0}) {
    if (widget.tape.isEmpty || !_scrollController.hasClients) return;
    final target = widget.tape.locate(widget.globalMs);
    final memo = widget.tape.memos[target.memoIndex];
    final geometry = _paragraphKeys[memo.id]?.currentState?.wordGeometryAt(
      target.localMs,
    );
    if (geometry == null) {
      _followFallback(generation, memo, attempt);
      return;
    }
    final (render, wordRect) = geometry;
    final viewport = RenderAbstractViewport.maybeOf(render);
    if (viewport == null) return;
    final position = _scrollController.position;
    final margin = math.min(88.0, position.viewportDimension * 0.25);
    // Scroll offsets that park the word on the top/bottom viewport edge
    // bound the comfortable window (word ≥ margin from either edge).
    final atTop = viewport.getOffsetToReveal(render, 0, rect: wordRect).offset;
    final atBottom = viewport
        .getOffsetToReveal(render, 1, rect: wordRect)
        .offset;
    var lower = atBottom + margin;
    var upper = atTop - margin;
    if (lower > upper) lower = upper = (lower + upper) / 2;
    final targetOffset = position.pixels
        .clamp(lower, upper)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((targetOffset - position.pixels).abs() < 1) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(targetOffset);
    } else {
      position.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// No measurable word at the playhead: a memo without words (yet) is
  /// oriented by its stamp; a memo the ListView hasn't built (virtualized
  /// far off-screen) gets a proportional hop so it builds, then a precise
  /// pass next frame.
  void _followFallback(int generation, Memo memo, int attempt) {
    final memoContext = _memoKeys[memo.id]?.currentContext;
    if (memoContext != null) {
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      Scrollable.ensureVisible(
        memoContext,
        alignment: 0.2,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    final position = _scrollController.position;
    final total = widget.tape.totalDurationMs;
    if (attempt >= 3 || total <= 0 || position.maxScrollExtent <= 0) return;
    position.jumpTo(
      (position.maxScrollExtent * widget.globalMs / total).clamp(
        0.0,
        position.maxScrollExtent,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _followGeneration) {
        _followPlayhead(generation, attempt: attempt + 1);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tape = widget.tape;
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      itemCount: tape.memoCount,
      itemBuilder: (context, i) {
        final memo = tape.memos[i];
        final key = _memoKeys.putIfAbsent(memo.id, GlobalKey.new);
        return Column(
          key: key,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MemoDivider(
              memo: memo,
              ordinal: i + 1,
              hue: context.tape.hues[memoHueIndex(widget.colorSeed, i)],
              first: i == 0,
              onRetry: widget.onRetryMemo == null
                  ? null
                  : () => widget.onRetryMemo!(memo.id),
              onCopy: memo.transcript?.isEmpty == false
                  ? () => _copyTranscript(memo)
                  : null,
              onEdit: widget.onEditMemo == null || memo.transcript == null
                  ? null
                  : () => widget.onEditMemo!(i),
              onSeparateSpeakers:
                  widget.onSeparateSpeakers != null &&
                      memo.transcript?.isEmpty == false &&
                      memo.transcript?.hasSpeakerTurns == false &&
                      memo.filePath.isNotEmpty
                  ? () => widget.onSeparateSpeakers!(i)
                  : null,
              onRename: widget.onRenameMemo == null
                  ? null
                  : () => widget.onRenameMemo!(i),
              onDelete: widget.onDeleteMemo == null
                  ? null
                  : () => widget.onDeleteMemo!(i),
            ),
            _memoBody(context, memo, i),
            const SizedBox(height: 4),
          ],
        );
      },
    );
  }

  /// The memo's words land on the clipboard as plain text (long-press on
  /// the paragraph, or the divider menu).
  Future<void> _copyTranscript(Memo memo) async {
    final text = memo.transcript?.dialogueText ?? '';
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.transcriptCopied)));
  }

  Widget _memoBody(BuildContext context, Memo memo, int index) {
    final transcript = memo.transcript;
    if (transcript != null) {
      if (transcript.isEmpty) {
        return _caption(context, context.l10n.noSpeech);
      }
      final paragraph = _MemoParagraph(
        key: _paragraphKeys.putIfAbsent(
          memo.id,
          GlobalKey<_MemoParagraphState>.new,
        ),
        memo: memo,
        memoIndex: index,
        tape: widget.tape,
        globalMs: widget.globalMs,
        onSeekGlobalMs: widget.onSeekGlobalMs,
        onRenameSpeaker: widget.onRenameSpeaker == null
            ? null
            : (speaker) => widget.onRenameSpeaker!(index, speaker),
        onCopy: () => _copyTranscript(memo),
      );
      final progress = widget.processing[memo.id];
      if (progress == null && !transcript.speakerAnalysisFailed) {
        return paragraph;
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          paragraph,
          if (progress != null) _ProcessingProgressStrip(progress: progress),
          if (progress == null && transcript.speakerAnalysisFailed)
            _caption(context, context.l10n.speakerAnalysisFailed),
        ],
      );
    }
    return switch (memo.status) {
      MemoStatus.transcribing => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ShimmerRows(),
          if (widget.processing[memo.id] case final progress?)
            _ProcessingProgressStrip(progress: progress),
        ],
      ),
      MemoStatus.failed => _caption(
        context,
        context.l10n.transcriptionFailedRetry,
        onTap: widget.onRetryMemo == null
            ? null
            : () => widget.onRetryMemo!(memo.id),
      ),
      // §14 "model missing/unavailable": captured, playable, queued —
      // enrichment starts the moment the model is provisioned.
      _ => _caption(
        context,
        widget.modelReady
            ? context.l10n.queuedForTranscription
            : context.l10n.waitingForModel,
      ),
    };
  }

  Widget _caption(BuildContext context, String text, {VoidCallback? onTap}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GestureDetector(
          onTap: onTap,
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              fontStyle: FontStyle.italic,
              color: context.tape.ink2,
              decoration: onTap == null ? null : TextDecoration.underline,
              decorationColor: context.tape.ink2,
            ),
          ),
        ),
      );
}

class _ProcessingProgressStrip extends StatelessWidget {
  const _ProcessingProgressStrip({required this.progress});

  final ProcessingProgress progress;

  @override
  Widget build(BuildContext context) {
    final label = switch (progress.stage) {
      ProcessingStage.transcribing => context.l10n.transcribing,
      ProcessingStage.uploadingAudio => context.l10n.progressUploadGemini,
      ProcessingStage.processingCloud => context.l10n.progressProcessingGemini,
      ProcessingStage.separatingSpeakers => context.l10n.separatingSpeakers,
      ProcessingStage.summarizing => context.l10n.summarizing,
      ProcessingStage.finished => '',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: context.tape.ink2)),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: progress.fraction,
            minHeight: 3,
            color: context.tape.ink2,
            backgroundColor: context.tape.line,
          ),
          if (progress.fraction != null)
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${(progress.fraction! * 100).round()}%',
                style: TextStyle(fontSize: 10, color: context.tape.ink2),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemoDivider extends StatelessWidget {
  const _MemoDivider({
    required this.memo,
    required this.ordinal,
    required this.hue,
    required this.first,
    this.onRetry,
    this.onCopy,
    this.onEdit,
    this.onSeparateSpeakers,
    this.onRename,
    this.onDelete,
  });

  final Memo memo;
  final int ordinal;
  final Color hue;
  final bool first;
  final VoidCallback? onRetry;

  /// The quiet per-memo menu at the stamp's right edge; entries appear only
  /// when their action is possible (copy needs words on the clipboard's
  /// side, edit an existing transcript, delete a wired-up confirm flow).
  final VoidCallback? onCopy;
  final VoidCallback? onEdit;
  final VoidCallback? onSeparateSpeakers;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  /// The gist line under the stamp (§5.3): the memo summary once it exists,
  /// a quiet progress note while the LLM works, a retry affordance when
  /// summarization permanently failed (§14). Null → no second line.
  (String, VoidCallback?)? _caption(BuildContext context) {
    if (memo.memoSummary != null) return (memo.memoSummary!, null);
    if (memo.status == MemoStatus.summarizing) {
      return (context.l10n.summarizing, null);
    }
    if (memo.status == MemoStatus.failed && memo.transcript != null) {
      return (context.l10n.summaryFailedRetry, onRetry);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tape = context.tape;
    final locale = Localizations.localeOf(context).toString();
    final stamp = DateFormat(
      'dd. MM. yyyy HH:mm',
      locale,
    ).format(memo.createdAt);
    final caption = _caption(context);
    return Container(
      margin: EdgeInsets.only(top: first ? 0 : 13, bottom: 11),
      padding: const EdgeInsets.only(top: 10),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: tape.line,
                  width: 1.5,
                  style: BorderStyle.solid,
                ),
              ),
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            color: hue,
            margin: const EdgeInsetsDirectional.only(top: 2, end: 9),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  memo.displayTitle == null
                      ? context.l10n.memoDivider(ordinal, stamp)
                      : '${memo.displayTitle} — $stamp',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: tape.ink,
                  ),
                ),
                if (caption != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: GestureDetector(
                      onTap: caption.$2,
                      child: Text(
                        caption.$1,
                        style: TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: tape.ink2,
                          decoration: caption.$2 == null
                              ? null
                              : TextDecoration.underline,
                          decorationColor: tape.ink2,
                          // The gist is content in the memo's language;
                          // progress/retry notes are UI chrome.
                          locale: caption.$1 == memo.memoSummary
                              ? contentLocale(memo.detectedLang)
                              : null,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (onCopy != null ||
              onEdit != null ||
              onSeparateSpeakers != null ||
              onRename != null ||
              onDelete != null)
            _menu(context),
        ],
      ),
    );
  }

  Widget _menu(BuildContext context) => SizedBox(
    width: 26,
    height: 18,
    child: PopupMenuButton<String>(
      tooltip: context.l10n.memoActions,
      padding: EdgeInsets.zero,
      icon: Icon(Icons.more_horiz, size: 16, color: context.tape.ink2),
      onSelected: (action) => switch (action) {
        'copy' => onCopy!(),
        'edit' => onEdit!(),
        'speakers' => onSeparateSpeakers!(),
        'rename' => onRename!(),
        _ => onDelete!(),
      },
      itemBuilder: (menuContext) => [
        if (onCopy != null)
          PopupMenuItem(
            value: 'copy',
            height: 38,
            child: Text(
              menuContext.l10n.copyTranscript,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        if (onEdit != null)
          PopupMenuItem(
            value: 'edit',
            height: 38,
            child: Text(
              menuContext.l10n.editTranscript,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        if (onRename != null)
          PopupMenuItem(
            value: 'rename',
            height: 38,
            child: Text(
              menuContext.l10n.renameMemo,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        if (onSeparateSpeakers != null)
          PopupMenuItem(
            value: 'speakers',
            height: 38,
            child: Text(
              menuContext.l10n.separateSpeakers,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        if (onDelete != null)
          PopupMenuItem(
            value: 'delete',
            height: 38,
            child: Text(
              menuContext.l10n.deleteMemo,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
      ],
    ),
  );
}

/// One memo's words as tappable spans with the current word highlighted;
/// a long-press anywhere in the paragraph copies the memo's transcription.
class _MemoParagraph extends StatefulWidget {
  const _MemoParagraph({
    super.key,
    required this.memo,
    required this.memoIndex,
    required this.tape,
    required this.globalMs,
    required this.onSeekGlobalMs,
    required this.onRenameSpeaker,
    required this.onCopy,
  });

  final Memo memo;
  final int memoIndex;
  final Tape tape;
  final int globalMs;
  final ValueChanged<int>? onSeekGlobalMs;
  final ValueChanged<int>? onRenameSpeaker;
  final VoidCallback onCopy;

  @override
  State<_MemoParagraph> createState() => _MemoParagraphState();
}

class _MemoParagraphState extends State<_MemoParagraph> {
  final List<TapGestureRecognizer> _recognizers = [];
  final _textKey = GlobalKey();

  Iterable<({String text, Word? word, int? speaker, int? time})>
  _parts() sync* {
    final transcript = widget.memo.transcript!;
    final showTurns = transcript.hasSpeakerTurns;
    Word? previous;
    for (final segment in transcript.segments) {
      if (segment.words.isEmpty) continue;
      if (showTurns) {
        if (previous != null) {
          yield (text: '\n\n', word: null, speaker: null, time: null);
          previous = null;
        }
        final id = segment.speaker;
        if (id != null) {
          yield (
            text: transcript.speakerLabel(id),
            word: null,
            speaker: id,
            time: null,
          );
          final seconds = segment.startMs ~/ 1000;
          final display =
              '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
          yield (
            text: '  ·  $display\n',
            word: null,
            speaker: null,
            time: segment.startMs,
          );
        }
      }
      for (final word in segment.words) {
        if (previous != null) {
          final separator = wordSeparator(previous.text, word.text);
          if (separator.isNotEmpty) {
            yield (text: separator, word: null, speaker: null, time: null);
          }
        }
        yield (text: word.text, word: word, speaker: null, time: word.startMs);
        previous = word;
      }
    }
  }

  TapGestureRecognizer _tap(VoidCallback callback) {
    final recognizer = TapGestureRecognizer()..onTap = callback;
    _recognizers.add(recognizer);
    return recognizer;
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  /// The paragraph's render object plus the local rect of the word under
  /// [localMs] — between words the upcoming word answers, past the last
  /// word the last one does. Null before layout or with no words at all.
  /// Character offsets mirror [build]: words separated by [wordSeparator]
  /// (a space, or nothing between CJK neighbours).
  (RenderParagraph, Rect)? wordGeometryAt(int localMs) {
    final render = _textKey.currentContext?.findRenderObject();
    if (render is! RenderParagraph || !render.hasSize) return null;
    var offset = 0;
    var start = -1, end = -1;
    var found = false;
    for (final part in _parts()) {
      final word = part.word;
      if (!found && word != null) {
        start = offset;
        end = offset + word.text.length;
        found = word.endMs > localMs;
      }
      offset += part.text.length;
      if (found) break;
    }
    if (start < 0) return null;
    final boxes = render.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: end),
    );
    if (boxes.isEmpty) return null;
    var rect = boxes.first.toRect();
    for (final box in boxes.skip(1)) {
      rect = rect.expandToInclude(box.toRect());
    }
    return (render, rect);
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final tape = context.tape;
    final spans = <InlineSpan>[];
    for (final part in _parts()) {
      final speaker = part.speaker;
      if (speaker != null) {
        final rename = widget.onRenameSpeaker;
        spans.add(
          TextSpan(
            text: part.text,
            recognizer: rename == null ? null : _tap(() => rename(speaker)),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
        continue;
      }
      final time = part.time;
      if (time == null) {
        spans.add(TextSpan(text: part.text));
        continue;
      }
      final start = widget.tape.toGlobalMs(widget.memoIndex, time);
      final word = part.word;
      final isCurrent =
          word != null &&
          widget.globalMs >= start &&
          widget.globalMs <
              widget.tape.toGlobalMs(widget.memoIndex, word.endMs);
      spans.add(
        TextSpan(
          text: part.text,
          recognizer: _tap(() => widget.onSeekGlobalMs?.call(start)),
          style: isCurrent
              ? TextStyle(
                  backgroundColor: tape.highlight,
                  fontWeight: FontWeight.w700,
                )
              : word == null
              ? TextStyle(color: tape.ink2)
              : null,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onLongPress: widget.onCopy,
        child: KeyedSubtree(
          key: ValueKey('transcript-paragraph-${widget.memo.id}'),
          child: Text.rich(
            TextSpan(children: spans),
            key: _textKey,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.75,
              color: tape.ink,
              // Han unification: kanji vs hanzi glyph variants follow the
              // memo's language, not the app locale.
              locale: contentLocale(widget.memo.transcript!.languageCode),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gentle "transcribing…" placeholder (§5.3) — three sliding-sheen rows.
class _ShimmerRows extends StatefulWidget {
  const _ShimmerRows();

  @override
  State<_ShimmerRows> createState() => _ShimmerRowsState();
}

class _ShimmerRowsState extends State<_ShimmerRows>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tape = context.tape;
    // §13: the sheen is decoration; a screen reader hears the status.
    return Semantics(
      label: context.l10n.transcribing,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final width in const [0.88, 0.72, 0.81])
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Container(
                height: 11,
                margin: const EdgeInsets.symmetric(vertical: 4.5),
                width: width * 300,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [tape.line, tape.highlight, tape.line],
                    stops: const [0.3, 0.5, 0.7],
                    begin: Alignment(-2 + 4 * _controller.value, 0),
                    end: Alignment(-1 + 4 * _controller.value, 0),
                    tileMode: TileMode.clamp,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
