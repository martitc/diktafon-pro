import 'package:diktafon/domain/models.dart';
import 'package:diktafon/services/providers/llm/summary_prompts.dart';
import 'package:diktafon/services/providers/summarization_provider.dart';
import 'package:flutter_test/flutter_test.dart';

Transcript transcriptOf(List<String> lines) => Transcript(
  languageCode: 'cs',
  segments: [
    for (final line in lines)
      Segment(
        startMs: 0,
        endMs: 1000,
        words: [
          for (final word in line.split(' '))
            Word(text: word, startMs: 0, endMs: 100),
        ],
      ),
  ],
);

void main() {
  group('prompt building', () {
    test(
      'long memos include the whole transcript and preserve bullet lines',
      () async {
        final t = transcriptOf([
          'Inici de la reunió',
          List.filled(7000, 'paraula').join(' '),
          'Acció acordada al final',
        ]);
        final prompts = <LlmPrompt>[];
        final summary = await summarizeMemoContent(
          t,
          languageCode: 'ca',
          complete: (prompt) async {
            prompts.add(prompt);
            return '• Acord ${prompts.length}\n• Pas següent';
          },
        );

        expect(prompts.length, greaterThan(1));
        expect(prompts.first.user, contains('Inici de la reunió'));
        expect(prompts.last.user, contains('Acció acordada al final'));
        for (final prompt in prompts) {
          expect(prompt.user, contains('Catalan'));
          expect(prompt.preserveLineBreaks, isTrue);
          expect(estimateTokens(prompt.user), lessThan(3500));
        }
        final textSent = prompts.map((p) => p.user).join();
        expect(RegExp(r'\bparaula\b').allMatches(textSent).length, 7000);
        expect(summary, startsWith('• Acord 1\n• Pas següent\n'));
        expect(summary, endsWith('• Acord ${prompts.length}\n• Pas següent'));
      },
    );

    test('a short memo still uses a single sentence', () async {
      final summary = await summarizeMemoContent(
        transcriptOf(['Revisar el presupuesto']),
        languageCode: 'es',
        complete: (prompt) async {
          expect(prompt.user, contains('Spanish'));
          expect(prompt.user, contains('one short sentence'));
          expect(prompt.preserveLineBreaks, isFalse);
          return 'Hay que revisar el presupuesto.';
        },
      );
      expect(summary, 'Hay que revisar el presupuesto.');
    });

    test('memo prompt carries the transcript and pins the output language', () {
      final prompt = memoSummaryPrompt(
        transcriptOf(['koupit mléko a chleba']),
        languageCode: 'cs',
      );
      expect(prompt.user, contains('koupit mléko a chleba'));
      expect(prompt.user, contains('Czech'));
      expect(
        prompt.user,
        contains('one short sentence'),
        reason: 'gists are single-sentence (§6.7 revised 2026-07-14)',
      );
      expect(
        prompt.user,
        contains('/no_think'),
        reason: 'Qwen3 soft switch — no thinking tokens on-device',
      );
      expect(prompt.maxTokens, greaterThan(0));
    });

    test(
      'custom instructions affect only local memo and cassette summaries',
      () {
        final memo = memoSummaryPrompt(
          transcriptOf(['koupit mléko a chleba']),
          languageCode: 'cs',
          instructions: 'Use bullet points.',
        );
        final cassette = cassetteSummaryPrompt(
          previousSummary: null,
          newMemos: [
            MemoDigest(memoSummary: 'mléko', createdAt: DateTime(2026)),
          ],
          languageCode: 'cs',
          instructions: 'Emphasize decisions.',
        );
        final title = titlePrompt('Nákupy', languageCode: 'cs');

        expect(memo.user, contains('Use bullet points.'));
        expect(cassette.user, contains('Emphasize decisions.'));
        expect(title.user, isNot(contains('Use bullet points.')));
        expect(title.user, isNot(contains('Emphasize decisions.')));
      },
    );

    test('blank custom instructions preserve the default prompt', () {
      final transcript = transcriptOf(['koupit mléko']);
      expect(
        memoSummaryPrompt(transcript, languageCode: 'cs').user,
        memoSummaryPrompt(
          transcript,
          languageCode: 'cs',
          instructions: '  ',
        ).user,
      );
    });

    test('unknown language codes fall back to the code itself', () {
      expect(languageName('cs'), 'Czech');
      expect(languageName('tr'), 'Turkish');
      expect(languageName('ru'), 'Russian');
      expect(languageName('ko'), 'Korean');
      expect(languageName('xx'), 'xx');
    });

    test(
      'languageName is total over the whisper language set (§13 wave 2)',
      () {
        // whisper.cpp's g_lang, v3 vocab — any of these can land in
        // detectedLang under auto-detect (D8) and must resolve to an English
        // name, never to a raw code inside the prompt.
        const whisperCodes = [
          'en',
          'zh',
          'de',
          'es',
          'ru',
          'ko',
          'fr',
          'ja',
          'pt',
          'tr',
          'pl',
          'ca',
          'nl',
          'ar',
          'sv',
          'it',
          'id',
          'hi',
          'fi',
          'vi',
          'he',
          'uk',
          'el',
          'ms',
          'cs',
          'ro',
          'da',
          'hu',
          'ta',
          'no',
          'th',
          'ur',
          'hr',
          'bg',
          'lt',
          'la',
          'mi',
          'ml',
          'cy',
          'sk',
          'te',
          'fa',
          'lv',
          'bn',
          'sr',
          'az',
          'sl',
          'kn',
          'et',
          'mk',
          'br',
          'eu',
          'is',
          'hy',
          'ne',
          'mn',
          'bs',
          'kk',
          'sq',
          'sw',
          'gl',
          'mr',
          'pa',
          'si',
          'km',
          'sn',
          'yo',
          'so',
          'af',
          'oc',
          'ka',
          'be',
          'tg',
          'sd',
          'gu',
          'am',
          'yi',
          'lo',
          'uz',
          'fo',
          'ht',
          'ps',
          'tk',
          'nn',
          'mt',
          'sa',
          'lb',
          'my',
          'bo',
          'tl',
          'mg',
          'as',
          'tt',
          'haw',
          'ln',
          'ha',
          'ba',
          'jw',
          'su',
          'yue',
        ];
        expect(whisperCodes, hasLength(100));
        for (final code in whisperCodes) {
          expect(
            languageName(code),
            isNot(code),
            reason: 'prompts would read "Write a summary in $code"',
          );
          expect(
            languageName(code),
            matches(RegExp(r'^[A-Z]')),
            reason: '$code should resolve to an English display name',
          );
        }
      },
    );

    test('script-qualified Chinese pins the script; unknown subtags fall '
        'back to the base language', () {
      expect(languageName('zh-Hans'), 'Simplified Chinese');
      expect(languageName('zh-Hant'), 'Traditional Chinese');
      expect(languageName('zh'), 'Chinese');
      expect(languageName('pt-BR'), 'Portuguese');
    });

    test('overlong transcripts are truncated to the context budget', () {
      final prompt = memoSummaryPrompt(
        transcriptOf([List.filled(9000, 'slovo').join(' ')]),
        languageCode: 'cs',
      );
      expect(
        prompt.user.length,
        lessThan(3 * transcriptTokenBudget + 500),
        reason: 'latin ~3 chars/token: clamp + instruction overhead',
      );
      expect(prompt.user, contains('…'));
    });

    test('first cassette update has no previous summary; later ones fold', () {
      final digests = [
        MemoDigest(memoSummary: 'první', createdAt: DateTime(2026)),
      ];
      final first = cassetteSummaryPrompt(
        previousSummary: null,
        newMemos: digests,
        languageCode: 'cs',
      );
      expect(first.user, isNot(contains('Current overview')));
      expect(first.user, contains('- první'));

      final folding = cassetteSummaryPrompt(
        previousSummary: 'starý přehled',
        newMemos: digests,
        languageCode: 'cs',
      );
      expect(folding.user, contains('starý přehled'));
      expect(folding.user, contains('Newly added'));
    });

    test('title prompt asks for the topic in 1–4 words, not a recap', () {
      final prompt = titlePrompt('nákupy na víkend', languageCode: 'cs');
      expect(prompt.user, contains('nákupy na víkend'));
      expect(prompt.user, contains('1–4 words'));
      expect(
        prompt.user,
        contains('what the memos are about'),
        reason:
            'the title distills the topic ("Shopping list"), it does '
            'not compress the overview',
      );
    });
  });

  group('per-script token estimation', () {
    test('denser scripts cost more tokens for the same char count', () {
      final latin = estimateTokens('a' * 300);
      final cyrillic = estimateTokens('ж' * 300);
      final hangul = estimateTokens('가' * 300);
      final han = estimateTokens('中' * 300);
      expect(latin, 100, reason: '~3 chars/token for latin');
      expect(cyrillic, greaterThan(latin));
      expect(hangul, greaterThan(cyrillic));
      expect(han, greaterThan(hangul));
      expect(han, 300, reason: '~1 char/token for Han');
    });

    test('truncateTokens keeps short text; cuts dense text earlier', () {
      expect(truncateTokens('короткий текст', 100), 'короткий текст');
      final latinCut = truncateTokens('a' * 600, 100);
      final hangulCut = truncateTokens('가' * 600, 100);
      expect(latinCut, endsWith('…'));
      expect(hangulCut, endsWith('…'));
      expect(
        hangulCut.length,
        lessThan(latinCut.length),
        reason: 'Hangul spends the token budget in fewer chars',
      );
    });

    test('a Korean transcript is clamped to fewer chars than a latin one', () {
      final latin = memoSummaryPrompt(
        transcriptOf([List.filled(9000, 'word').join(' ')]),
        languageCode: 'en',
      );
      final korean = memoSummaryPrompt(
        transcriptOf([List.filled(9000, '메모').join(' ')]),
        languageCode: 'ko',
      );
      expect(korean.user, contains('…'));
      expect(korean.user.length, lessThan(latin.user.length));
    });
  });

  group('output cleanup', () {
    test('structured summaries keep each bullet on its own line', () {
      expect(
        cleanLlmOutput(
          '<think>omitted</think>\r\n• Acord  tècnic\n\n - Data de revisió',
          preserveLineBreaks: true,
        ),
        '• Acord tècnic\n- Data de revisió',
      );
    });

    test('strips closed think blocks and surrounding whitespace', () {
      expect(
        cleanLlmOutput('<think>\nhmm\n</think>\n\n  Koupit mléko.  '),
        'Koupit mléko.',
      );
      expect(cleanLlmOutput('<think></think>Text'), 'Text');
    });

    test(
      'drops an unclosed think block entirely (token cap hit mid-think)',
      () {
        expect(cleanLlmOutput('<think>endless reasoning about milk'), '');
        expect(cleanLlmOutput('Summary. <think>tail'), 'Summary.');
      },
    );

    test('unwraps quotes the model added despite instructions', () {
      expect(cleanLlmOutput('"Nákupní seznam"'), 'Nákupní seznam');
      expect(cleanLlmOutput('„Nákupy“'), 'Nákupy');
    });

    test('collapses newlines — stored summaries are flowing text', () {
      expect(cleanLlmOutput('Bod jedna.\nBod dva.'), 'Bod jedna. Bod dva.');
    });

    test(
      'titles lose list markers, trailing punctuation and excess length',
      () {
        expect(cleanTitle('- Nákupní seznam.'), 'Nákupní seznam');
        expect(
          cleanTitle('<think></think>\n**Nákupy**'.replaceAll('*', '')),
          'Nákupy',
        );
        expect(
          cleanTitle(List.filled(30, 'slovo').join(' ')).length,
          lessThanOrEqualTo(60),
        );
      },
    );
  });
}
