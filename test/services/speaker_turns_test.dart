import 'package:diktafon/domain/models.dart';
import 'package:diktafon/domain/speaker_turns.dart';
import 'package:diktafon/domain/transcript_edit.dart';
import 'package:flutter_test/flutter_test.dart';

Segment line(String text, int start, {int? speaker}) => Segment(
  startMs: start,
  endMs: start + 300,
  words: [Word(text: text, startMs: start, endMs: start + 300)],
  speaker: speaker,
);

void main() {
  test(
    'keeps stable labels, applies clear names, and preserves every word',
    () {
      final original = Transcript(
        languageCode: 'es',
        segments: [
          line('¿Empezamos?', 100),
          line('Em dic Jordi.', 1000),
          line('Soy Ana.', 2000),
          line('Marta enviará el informe.', 3000),
          line('Sí.', 4000),
        ],
      );
      final result = assignSpeakerTurns(original, const [
        SpeakerRegion(0, 500, 7),
        SpeakerRegion(900, 1400, 1),
        SpeakerRegion(1900, 3400, 7),
        SpeakerRegion(3900, 4500, 1),
      ]);

      expect(result.speakerNames, {1: 'Ana', 2: 'Jordi'});
      expect(result.segments.map((s) => s.speaker), [1, 2, 1, 2]);
      expect(
        result.dialogueText,
        contains('[00:00:02] **Ana:** Soy Ana. Marta enviará'),
      );
      expect(
        result.segments.expand((s) => s.words),
        original.segments.expand((s) => s.words),
      );
      final renamed = result.withSpeakerName(1, 'Anna');
      final restored = Transcript.fromJson(renamed.toJson());
      expect(restored.speakerNames, {1: 'Anna', 2: 'Jordi'});
      expect(
        restored.dialogueText,
        startsWith('[00:00:00] **Anna:** ¿Empezamos?'),
      );
    },
  );

  test('keeps overlapping and uncovered words without attributing them', () {
    final original = Transcript(
      languageCode: 'es',
      segments: [line('Exacto.', 100), line('Gracias.', 1000)],
    );
    final result = assignSpeakerTurns(original, const [
      SpeakerRegion(0, 500, 0),
      SpeakerRegion(0, 800, 1),
    ]);
    expect(result.segments.map((s) => s.speaker), [null, null]);
    expect(result.plainText, original.plainText);
  });

  test('leaves a fleeting false speaker unattributed', () {
    final original = Transcript(
      languageCode: 'es',
      segments: [
        Segment(
          startMs: 100,
          endMs: 1700,
          words: [
            Word(text: 'Soy', startMs: 100, endMs: 500),
            Word(text: 'Elena.', startMs: 500, endMs: 900),
          ],
        ),
        line('Soy Marcos.', 8100),
        line('Sí.', 17000),
      ],
    );

    final result = assignSpeakerTurns(original, const [
      SpeakerRegion(0, 7000, 7),
      SpeakerRegion(8000, 16000, 1),
      SpeakerRegion(16800, 18200, 9),
    ]);

    expect(result.segments.map((s) => s.speaker), [1, 2, null]);
    expect(result.speakerNames, {1: 'Elena', 2: 'Marcos'});
    expect(
      result.segments.expand((s) => s.words).map((w) => w.text),
      original.segments.expand((s) => s.words).map((w) => w.text),
    );
  });

  test(
    'keeps generic labels for third-party mentions and conflicting names',
    () {
      final result = assignSpeakerTurns(
        Transcript(
          languageCode: 'ca',
          segments: [
            line('Soc infermera.', 0),
            line('Marta enviarà l’informe.', 500),
            line('Em dic Joana.', 4000),
            line('Em dic Júlia.', 5000),
          ],
        ),
        const [SpeakerRegion(0, 900, 0), SpeakerRegion(3900, 5400, 1)],
      );
      expect(result.speakerNames, isEmpty);
      expect(result.dialogueText, contains('Person 2:'));
    },
  );

  test('infers a name from a direct address on the preceding turn', () {
    final result = assignSpeakerTurns(
      Transcript(
        languageCode: 'es',
        segments: [
          line('Hola, Marta, ¿cómo estás?', 0),
          line('Bien, gracias.', 1000),
          line('¿Y tú?', 2000),
        ],
      ),
      const [
        SpeakerRegion(0, 900, 0),
        SpeakerRegion(900, 1900, 1),
        SpeakerRegion(1900, 2600, 0),
      ],
    );

    expect(result.speakerNames, {2: 'Marta'});
    expect(
      result.dialogueText,
      contains('[00:00:01] **Marta:** Bien, gracias.'),
    );
  });

  test('loads and re-exports a transcript saved before speaker detection', () {
    final json = {
      'lang': 'ca',
      'segments': [
        {
          's': 10,
          'e': 20,
          'w': [
            {'t': 'Hola', 's': 10, 'e': 20},
          ],
        },
      ],
    };
    final loaded = Transcript.fromJson(json);
    expect(loaded.dialogueText, 'Hola');
    expect(loaded.toJson(), json);
  });

  test(
    'editing words retains IDs and names even near the end of a long note',
    () {
      final original = Transcript(
        languageCode: 'ca',
        speakerNames: const {1: 'Anna', 2: 'Joana'},
        segments: [
          line('Bon dia.', 1000, speaker: 1),
          line('Gràcies.', 2000, speaker: 2),
          line('Fins aviat.', 2399000, speaker: 1),
        ],
      );
      final edited = retimeEditedTranscript(
        original,
        'Bon dia.\nMoltes gràcies.\nFins aviat.',
        memoDurationMs: 2400000,
      )!;
      expect(edited.segments.map((s) => s.speaker), [1, 2, 1]);
      expect(edited.speakerNames, original.speakerNames);
      expect(edited.dialogueText, endsWith('[00:39:59] **Anna:** Fins aviat.'));
    },
  );

  test('formats timestamps as unbounded HH:MM:SS', () {
    expect(formatTranscriptTimestamp(0), '00:00:00');
    expect(formatTranscriptTimestamp(3_723_000), '01:02:03');
    expect(formatTranscriptTimestamp(360_000_000), '100:00:00');
    expect(formatTranscriptTimestamp(-1), '00:00:00');
  });
}
