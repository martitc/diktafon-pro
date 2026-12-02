import 'models.dart';

/// A voiced interval on the original timeline, with an engine-local ID.
class SpeakerRegion {
  const SpeakerRegion(this.startMs, this.endMs, this.speaker);

  final int startMs;
  final int endMs;
  final int speaker;
}

Transcript assignSpeakerTurns(
  Transcript source,
  Iterable<SpeakerRegion> regions, {
  bool preserveNames = false,
}) {
  if (source.isEmpty) return source;
  final sorted = regions.where((r) => r.endMs > r.startMs).toList()
    ..sort((a, b) => a.startMs.compareTo(b.startMs));
  if (!preserveNames) {
    // Very short clusters are often fragments of a neighboring voice. Keep
    // their words, but do not turn a fleeting cluster into a new person.
    const minSpeakerEvidenceMs = 4000;
    const minSpeakerSharePercent = 15;
    final evidence = <int, List<SpeakerRegion>>{};
    for (final region in sorted) {
      evidence.putIfAbsent(region.speaker, () => []).add(region);
    }
    final durations = <int, int>{};
    for (final entry in evidence.entries) {
      var end = -1;
      var duration = 0;
      for (final region in entry.value) {
        if (region.startMs >= end) {
          duration += region.endMs - region.startMs;
        } else if (region.endMs > end) {
          duration += region.endMs - end;
        }
        if (region.endMs > end) end = region.endMs;
      }
      durations[entry.key] = duration;
    }
    final totalEvidence = durations.values.fold<int>(0, (a, b) => a + b);
    final established = {
      for (final entry in durations.entries)
        if (entry.value >= minSpeakerEvidenceMs ||
            entry.value * 100 >= totalEvidence * minSpeakerSharePercent)
          entry.key,
    };
    sorted.removeWhere((region) => !established.contains(region.speaker));
  }
  final speakers = <int, int>{};
  final output = <Segment>[];
  var cursor = 0;
  var words = <Word>[];
  int? speaker;

  void flush() {
    if (words.isEmpty) return;
    output.add(
      Segment(
        startMs: words.first.startMs,
        endMs: words.last.endMs,
        words: words,
        speaker: speaker,
      ),
    );
    words = [];
  }

  int? matchSpeaker(Word word) {
    final midpoint = (word.startMs + word.endMs) ~/ 2;
    while (cursor < sorted.length && sorted[cursor].endMs <= midpoint) {
      cursor++;
    }
    int? matched;
    for (
      var i = cursor;
      i < sorted.length && sorted[i].startMs <= midpoint;
      i++
    ) {
      final region = sorted[i];
      if (region.endMs <= midpoint) continue;
      if (matched != null && matched != region.speaker) return null;
      matched = region.speaker;
    }
    return matched;
  }

  for (final segment in source.segments) {
    final matches = segment.words.map(matchSpeaker).toList();
    final known = preserveNames
        ? matches.whereType<int>().toSet()
        : const <int>{};
    // Newly typed words can be timed just outside the original interval. If
    // the rest of the edited line belongs to one voice, keep its speaker.
    final fallback = known.length == 1 ? known.single : null;
    for (final (index, word) in segment.words.indexed) {
      final matched = matches[index] ?? fallback;
      final id = matched == null || preserveNames
          ? matched
          : speakers.putIfAbsent(matched, () => speakers.length + 1);
      if (speaker != id ||
          (words.isNotEmpty && word.startMs - words.last.endMs > 1800)) {
        flush();
      }
      speaker = id;
      words.add(word);
    }
    if (speaker == null) flush();
  }
  flush();

  if (output.every((s) => s.speaker == null)) {
    return Transcript(
      languageCode: source.languageCode,
      segments: source.segments,
      speakerAnalysisFailed: !preserveNames,
    );
  }
  return Transcript(
    languageCode: source.languageCode,
    segments: output,
    speakerNames: preserveNames
        ? source.speakerNames
        : _introducedNames(output),
  );
}

// Require a first-person introduction at a sentence boundary and a
// capitalized name. Third-party mentions never qualify.
final _introduction = RegExp(
  r"(?:^|[.!?]\s+)(?:[Hh]ola\s*,\s*)?"
  r"(?:[Ss]oy|[Ss]óc|[Ss]oc|[Mm]e llamo|[Mm]i nombre es|[Ee]m dic|[Ee]l meu nom és)\s+"
  r"([A-ZÀ-Ü][a-zà-ÿ·’'-]+(?: [A-ZÀ-Ü][a-zà-ÿ·’'-]+){0,2})"
  r"(?=\s*[,.;!?]|\s+(?:y|i)\s|$)",
);
// An explicit greeting or call makes a direct address less ambiguous.
final _directAddress = RegExp(
  r"^\s*(?:[Hh]ola|[Bb]on dia|[Bb]ona tarda|[Ee]i|[Oo]ye|[Ee]scolta|[Pp]erdona|[Dd]isculpa)\s*,?\s+"
  r"([A-ZÀ-Ü][a-zà-ÿ·’'-]+(?: [A-ZÀ-Ü][a-zà-ÿ·’'-]+){0,2})(?=\s*[,!.?]|$)",
);
final _roles = {
  'doctor',
  'doctora',
  'médico',
  'médica',
  'metge',
  'metgessa',
  'infermera',
  'infermer',
  'enfermera',
  'enfermero',
  'paciente',
  'pacient',
  'director',
  'directora',
  'abogado',
  'abogada',
};

Map<int, String> _introducedNames(Iterable<Segment> segments) {
  final turns = segments.toList();
  final introductions = <int, Map<String, String>>{};
  final addressed = <int, Map<String, String>>{};

  void addName(Map<int, Map<String, String>> target, int speaker, String name) {
    final normalized = name.toLowerCase();
    if (_roles.contains(normalized)) return;
    (target[speaker] ??= {})[normalized] = name;
  }

  for (final (index, segment) in turns.indexed) {
    final id = segment.speaker;
    if (id == null) continue;
    for (final match in _introduction.allMatches(segment.text)) {
      addName(introductions, id, match[1]!);
    }
    if (index + 1 < turns.length) {
      final next = turns[index + 1];
      final name = _directAddress.firstMatch(segment.text)?[1];
      if (name != null &&
          next.speaker != null &&
          next.speaker != id &&
          next.startMs - segment.endMs <= 3000) {
        addName(addressed, next.speaker!, name);
      }
    }
  }

  final resolved = <int, String>{};
  for (final id in {...introductions.keys, ...addressed.keys}) {
    final introduced = introductions[id];
    final inferred = introduced == null || introduced.isEmpty
        ? addressed[id]
        : introduced;
    if (inferred?.length == 1) resolved[id] = inferred!.values.single;
  }
  final occurrences = <String, int>{};
  for (final name in resolved.values) {
    final normalized = name.toLowerCase();
    occurrences.update(normalized, (count) => count + 1, ifAbsent: () => 1);
  }
  return {
    for (final entry in resolved.entries)
      if (occurrences[entry.value.toLowerCase()] == 1) entry.key: entry.value,
  };
}
