import 'dart:convert';
import 'dart:io';

import 'package:diktafon/domain/models.dart';
import 'package:diktafon/services/audio/pcm_decoder.dart';
import 'package:diktafon/services/providers/speakers/local_speaker_analyzer.dart';
import 'package:diktafon/services/providers/speakers/speaker_models.dart';
import 'package:diktafon/services/providers/transcription_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

class FixtureDecoder implements PcmDecoder {
  @override
  Future<void> decodeToF32(String sourcePath, String destinationPath) async {
    await File(sourcePath).copy(destinationPath);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const root = String.fromEnvironment('DIKTAFON_SPEAKER_FIXTURES');

  testWidgets('separates recurring speakers locally in es and ca', (_) async {
    final models = SpeakerModels(Directory(root));
    expect(models.ready, isTrue);
    final analyzer = LocalSpeakerAnalyzer(models, FixtureDecoder());

    for (final (fixture, language, texts) in const [
      (
        'es-largo',
        'es',
        [
          'Me llamo Elena.',
          'Soy Marcos.',
          'Revisaré el presupuesto.',
          'Enviaré el enlace.',
        ],
      ),
      (
        'ca-largo',
        'ca',
        [
          'Em dic Anna.',
          'Em dic Joana.',
          'Revisaré el pressupost.',
          'Enviaré l’enllaç.',
        ],
      ),
    ]) {
      final boundaries =
          (jsonDecode(File('$root/$fixture.json').readAsStringSync()) as List)
              .cast<List<dynamic>>();
      final source = Transcript(
        languageCode: language,
        segments: [
          for (final (i, boundary) in boundaries.indexed)
            Segment(
              startMs: boundary.first as int,
              endMs: boundary.last as int,
              words: [
                for (final (j, token) in texts[i].split(' ').indexed)
                  Word(
                    text: token,
                    startMs: (boundary.first as int) + 600 + j * 150,
                    endMs: (boundary.first as int) + 750 + j * 150,
                  ),
              ],
            ),
        ],
      );
      final transcript = await analyzer.separate(
        AudioRef('$root/$fixture.f32'),
        source,
        CancelToken(),
      );
      expect(transcript.speakerAnalysisFailed, isFalse, reason: fixture);
      expect(transcript.segments.map((s) => s.speaker).whereType<int>(), [
        1,
        2,
        1,
        2,
      ], reason: fixture);
      expect(
        transcript.speakerNames,
        language == 'es' ? {1: 'Elena', 2: 'Marcos'} : {1: 'Anna', 2: 'Joana'},
      );
      expect(
        transcript.segments.expand((s) => s.words).map((w) => w.text),
        source.segments.expand((s) => s.words).map((w) => w.text),
      );
    }
  }, skip: root.isEmpty);
}
