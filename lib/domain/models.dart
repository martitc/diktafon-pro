/// Domain entities (§4.1) — pure Dart, no I/O, no Flutter imports.
library;

import 'script.dart';

/// Memo lifecycle (§4.3). A memo is always playable from `stored` onward;
/// everything after is best-effort enrichment.
enum MemoStatus {
  stored,
  transcribing,
  transcribed,
  summarizing,
  ready,
  failed;

  static MemoStatus fromName(String name) =>
      MemoStatus.values.firstWhere((s) => s.name == name);
}

/// A named, topic-based collection of memos, rendered as one continuous tape.
class Cassette {
  const Cassette({
    required this.id,
    required this.label,
    required this.titleIsUserSet,
    required this.colorSeed,
    required this.summary,
    required this.summaryUpdatedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Null → placeholder shown; auto-suggested once content exists (D10).
  final String? label;

  /// Once the user edits the label, auto-suggestions stop overwriting it (D10).
  final bool titleIsUserSet;

  /// Stable base for the segment palette ordering (§10.2).
  final int colorSeed;

  /// Rolling cassette summary (§6.7); null until first summarization.
  final String? summary;
  final DateTime? summaryUpdatedAt;
  final DateTime createdAt;

  /// Drives home-grid recency ordering (§5.2).
  final DateTime updatedAt;
}

/// One recording: immutable audio + derived artifacts.
class Memo {
  const Memo({
    required this.id,
    required this.cassetteId,
    required this.filePath,
    required this.durationMs,
    required this.createdAt,
    required this.status,
    this.title,
    this.detectedLang,
    this.transcript,
    this.memoSummary,
  });

  final String id;
  final String cassetteId;
  final String filePath;
  final int durationMs;

  /// Chronological tape order (D6): tape = memos ORDER BY createdAt.
  final DateTime createdAt;
  final MemoStatus status;

  /// A title the person chose. Null means the UI may use [automaticTitle].
  final String? title;

  final String? detectedLang;
  final Transcript? transcript;

  /// The one-sentence "what the user meant to say" gist (§4.1). Null while
  /// pending — and permanently for short transcripts, which are their own
  /// summary (§6.7).
  final String? memoSummary;

  /// A short name from the first sentence of the transcript. It is computed
  /// so transcript edits and new transcription results update it automatically.
  String? get automaticTitle {
    final text = transcript?.plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text == null || text.isEmpty) return null;
    final stop = RegExp(r'[.!?。！？]').firstMatch(text);
    final sentence = stop == null ? text : text.substring(0, stop.end).trim();
    final runes = sentence.runes.toList();
    if (runes.length <= 56) return sentence;
    return '${String.fromCharCodes(runes.take(55)).trimRight()}…';
  }

  String? get displayTitle => title ?? automaticTitle;

  Memo withTitle(String? value) => Memo(
    id: id,
    cassetteId: cassetteId,
    filePath: filePath,
    durationMs: durationMs,
    createdAt: createdAt,
    status: status,
    title: value,
    detectedLang: detectedLang,
    transcript: transcript,
    memoSummary: memoSummary,
  );
}

/// Structured transcription output (§6.3) — engine-agnostic.
class Transcript {
  const Transcript({
    required this.languageCode,
    required this.segments,
    this.speakerNames = const {},
    this.speakerAnalysisFailed = false,
  });

  final String languageCode;
  final List<Segment> segments;
  final Map<int, String> speakerNames;
  final bool speakerAnalysisFailed;

  factory Transcript.fromJson(Map<String, dynamic> json) => Transcript(
    languageCode: json['lang'] as String,
    segments: (json['segments'] as List)
        .map((s) => Segment.fromJson(s as Map<String, dynamic>))
        .toList(),
    speakerNames: {
      for (final entry in (json['speakerNames'] as Map? ?? const {}).entries)
        if (int.tryParse(entry.key.toString()) case final int id)
          if (id > 0)
            if (entry.value case final String name) id: name,
    },
    speakerAnalysisFailed: json['speakerAnalysisFailed'] == true,
  );

  Map<String, dynamic> toJson() => {
    'lang': languageCode,
    'segments': segments.map((s) => s.toJson()).toList(),
    if (speakerNames.isNotEmpty)
      'speakerNames': {
        for (final e in speakerNames.entries) '${e.key}': e.value,
      },
    if (speakerAnalysisFailed) 'speakerAnalysisFailed': true,
  };

  /// Last known position, used when a restored memo has no playable file.
  int get endMs => segments.fold(
    0,
    (latest, segment) => segment.endMs > latest ? segment.endMs : latest,
  );

  bool get isEmpty => segments.every((s) => s.words.isEmpty);

  bool get hasSpeakerTurns => segments.any((s) => s.speaker != null);

  Transcript withSpeakerFailure() => Transcript(
    languageCode: languageCode,
    segments: segments,
    speakerNames: speakerNames,
    speakerAnalysisFailed: true,
  );

  String speakerLabel(int speaker) =>
      speakerNames[speaker] ?? 'Person $speaker';

  Transcript withSpeakerName(int speaker, String input) {
    final name = input.trim().replaceAll(RegExp(r'\s+'), ' ');
    final names = Map<int, String>.of(speakerNames);
    if (name.isEmpty) {
      names.remove(speaker);
    } else {
      names[speaker] = name;
    }
    return Transcript(
      languageCode: languageCode,
      segments: segments,
      speakerNames: Map.unmodifiable(names),
      speakerAnalysisFailed: speakerAnalysisFailed,
    );
  }

  /// One line per segment for text edits and estimates. Joins are script-aware:
  /// CJK words sit flush, spaced scripts keep their spaces.
  String get plainText =>
      segments.map((s) => s.text).where((line) => line.isNotEmpty).join('\n');

  /// Copy and export show the timestamp of each turn.
  String get dialogueText => _dialogueLines(timestamps: hasSpeakerTurns);

  /// Summary prompts retain speaker names without spending tokens on timestamps.
  String get summaryInputText => _dialogueLines(timestamps: false);

  String _dialogueLines({required bool timestamps}) {
    return segments
        .where((segment) => segment.words.isNotEmpty)
        .map((segment) {
          final time = timestamps
              ? '[${formatTranscriptTimestamp(segment.startMs)}] '
              : '';
          final id = segment.speaker;
          final name = id == null ? '' : speakerLabel(id);
          final label = id == null
              ? ''
              : (timestamps ? '**$name:** ' : '$name: ');
          return '$time$label${segment.text}';
        })
        .join('\n');
  }
}

String formatTranscriptTimestamp(int milliseconds) {
  final seconds = (milliseconds < 0 ? 0 : milliseconds) ~/ 1000;
  final hours = seconds ~/ 3600;
  final minutes = (seconds ~/ 60) % 60;
  final remainingSeconds = seconds % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${remainingSeconds.toString().padLeft(2, '0')}';
}

class Segment {
  const Segment({
    required this.startMs,
    required this.endMs,
    required this.words,
    this.speaker,
  });

  final int startMs;
  final int endMs;
  final List<Word> words;
  final int? speaker;

  String get text => joinWords(words.map((w) => w.text));

  factory Segment.fromJson(Map<String, dynamic> json) => Segment(
    startMs: json['s'] as int,
    endMs: json['e'] as int,
    words: (json['w'] as List)
        .map((w) => Word.fromJson(w as Map<String, dynamic>))
        .toList(),
    speaker: json['speaker'] as int?,
  );

  Map<String, dynamic> toJson() => {
    's': startMs,
    'e': endMs,
    'w': words.map((w) => w.toJson()).toList(),
    if (speaker != null) 'speaker': speaker,
  };
}

/// One timed word; offsets are local to the memo (§4.2 maps them globally).
class Word {
  const Word({required this.text, required this.startMs, required this.endMs});

  final String text;
  final int startMs;
  final int endMs;

  factory Word.fromJson(Map<String, dynamic> json) => Word(
    text: json['t'] as String,
    startMs: json['s'] as int,
    endMs: json['e'] as int,
  );

  Map<String, dynamic> toJson() => {'t': text, 's': startMs, 'e': endMs};
}
