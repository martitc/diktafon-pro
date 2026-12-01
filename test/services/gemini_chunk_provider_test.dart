import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:diktafon/services/audio/pcm_decoder.dart';
import 'package:diktafon/services/providers/credential_vault.dart';
import 'package:diktafon/services/providers/transcription_provider.dart';
import 'package:diktafon/services/providers/gemini/gemini_audio_chunks.dart';
import 'package:diktafon/services/providers/gemini/gemini_connection_probe.dart';
import 'package:diktafon/services/providers/gemini/gemini_transcription_provider.dart';

class _Vault extends CredentialVault {
  @override
  Future<String?> readGeminiKey() async => 'test-only-key';
}

class _Decoder implements PcmDecoder {
  @override
  Future<void> decodeToF32(String audioPath, String pcmPath) => File(
    pcmPath,
  ).writeAsBytes(Float32List(12 * 16000).buffer.asUint8List()).then((_) {});
}

void main() {
  test(
    'dedicated transcription uploads audio, requests no storage and cleans up',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'gemini-dedicated-',
      );
      final audio = await File(
        '${directory.path}/source.m4a',
      ).writeAsBytes([1, 2, 3]);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final origin = Uri.parse('http://127.0.0.1:${server.port}');
      addTearDown(() async {
        await server.close(force: true);
        await directory.delete(recursive: true);
      });
      final requests = <(String, String, String?, int, String)>[];
      server.listen((request) async {
        requests.add((
          request.method,
          request.uri.path,
          request.headers.value('x-goog-api-key'),
          request.contentLength,
          await utf8.decoder.bind(request).join(),
        ));
        switch (request.uri.path) {
          case '/upload/v1beta/files':
            request.response.headers.set(
              'x-goog-upload-url',
              origin.resolve('/upload-session').toString(),
            );
          case '/upload-session':
            request.response.write(
              jsonEncode({
                'file': {
                  'name': 'files/test-clip',
                  'uri':
                      'https://generativelanguage.googleapis.com/v1beta/files/test-clip',
                },
              }),
            );
          case '/v1beta/interactions':
            request.response.write(
              jsonEncode({
                'status': 'completed',
                'steps': [
                  {
                    'content': [
                      {
                        'text': 'Hola',
                        'annotations': [
                          {
                            'type': 'word_info',
                            'text': 'Hola',
                            'start_offset': '0.100s',
                            'end_offset': '0.400s',
                          },
                        ],
                      },
                    ],
                  },
                ],
              }),
            );
          case '/v1beta/files/test-clip':
            request.response.statusCode = HttpStatus.noContent;
          default:
            request.response.statusCode = HttpStatus.notFound;
        }
        await request.response.close();
      });
      final provider = GeminiTranscriptionProvider(
        vault: _Vault(),
        modelId: 'gemini-3.5-transcribe',
        apiBase: origin.resolve('/v1beta/'),
        probeDurationMs: (_) async => 450,
      );

      final result = await provider.transcribe(
        AudioRef(audio.path),
        languageCode: 'es',
      );

      expect(result.plainText, 'Hola');
      expect(result.segments.single.words.single.startMs, 100);
      expect(requests.map((r) => (r.$1, r.$2)), [
        ('POST', '/upload/v1beta/files'),
        ('POST', '/upload-session'),
        ('POST', '/v1beta/interactions'),
        ('DELETE', '/v1beta/files/test-clip'),
      ]);
      expect(requests.map((r) => r.$3), [
        'test-only-key',
        null,
        'test-only-key',
        'test-only-key',
      ]);
      expect(requests[1].$4, 3);
      expect((jsonDecode(requests[2].$5) as Map)['store'], false);
    },
  );

  test(
    'production adapter sends bounded WAV requests and resumes at failed part',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'gemini-provider-',
      );
      final audio = await File(
        '${directory.path}/source.m4a',
      ).writeAsString('source');
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        await server.close(force: true);
        await directory.delete(recursive: true);
      });
      var requests = 0;
      server.listen((request) async {
        requests++;
        final body = jsonDecode(await utf8.decoder.bind(request).join()) as Map;
        expect(
          request.uri.path,
          '/v1beta/models/gemini-2.5-flash:generateContent',
        );
        expect(request.uri.hasQuery, isFalse);
        expect(request.headers.value('x-goog-api-key'), 'test-only-key');
        final parts = body['contents'][0]['parts'] as List;
        expect(parts.any((p) => p.containsKey('fileData')), isFalse);
        final inline = parts.last['inlineData'];
        expect(inline['mimeType'], 'audio/wav');
        final wav = base64Decode(inline['data'] as String);
        expect(wav.length, lessThanOrEqualTo(44 + 5 * 16000 * 2));
        if (requests == 3) {
          request.response.statusCode = 503;
          request.response.write('private-provider-error-must-not-escape');
        } else {
          request.response.write(
            jsonEncode({
              'candidates': [
                {
                  'finishReason': 'STOP',
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'lang': 'es',
                          'segments': [
                            {
                              's': 1300,
                              'e': 1500,
                              'w': [
                                {'t': 'Hola', 's': 1300, 'e': 1500},
                              ],
                            },
                          ],
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
          );
        }
        await request.response.close();
      });
      final provider = GeminiTranscriptionProvider(
        vault: _Vault(),
        modelId: 'gemini-2.5-flash',
        chunks: GeminiAudioChunks(
          decoder: _Decoder(),
          chunkSeconds: 3,
          contextSeconds: 1,
        ),
        apiBase: Uri.parse('http://127.0.0.1:${server.port}/v1beta/'),
      );
      await expectLater(
        provider.transcribe(AudioRef(audio.path)),
        throwsA(
          isA<GeminiProbeException>().having(
            (e) => e.statusCode,
            'HTTP status',
            503,
          ),
        ),
      );
      final transcript = await provider.transcribe(AudioRef(audio.path));
      expect(requests, 5);
      expect(transcript.segments.map((s) => s.words.single.startMs), [
        1300,
        3300,
        6300,
        9300,
      ]);
      expect(await audio.readAsString(), 'source');
    },
  );
}
