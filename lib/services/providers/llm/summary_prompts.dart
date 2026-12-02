/// Prompt building + output cleanup for the local summarization LLM.
/// Pure Dart (unit-testable), engine-agnostic on the way in — the only
/// model-family accommodation is the trailing `/no_think` soft switch,
/// which Qwen3 honours and other instruct models ignore as noise.
library;

import '../../../domain/models.dart';
import '../../../domain/script.dart';
import '../summarization_provider.dart';

/// One chat exchange for the worker.
class LlmPrompt {
  const LlmPrompt(
    this.system,
    this.user, {
    required this.maxTokens,
    this.preserveLineBreaks = false,
  });

  final String system;
  final String user;
  final int maxTokens;
  final bool preserveLineBreaks;
}

/// Instructions are English (small models follow English instructions most
/// reliably); the *output* language is pinned explicitly (D8).
///
/// Total over the whole whisper language set (§13 wave 2): auto-detect can
/// hand any of these to the prompt layer, and a code the map missed would
/// read "Write a summary in nl". Script-qualified Chinese (D8 amendment)
/// resolves to an explicit script name — Qwen3 drifts Simplified otherwise.
/// Unknown codes fall back to their base subtag, then to the raw code.
String languageName(String code) =>
    _languageNames[code] ?? _languageNames[baseLanguageCode(code)] ?? code;

const _languageNames = <String, String>{
  'af': 'Afrikaans',
  'am': 'Amharic',
  'ar': 'Arabic',
  'as': 'Assamese',
  'az': 'Azerbaijani',
  'ba': 'Bashkir',
  'be': 'Belarusian',
  'bg': 'Bulgarian',
  'bn': 'Bengali',
  'bo': 'Tibetan',
  'br': 'Breton',
  'bs': 'Bosnian',
  'ca': 'Catalan',
  'cs': 'Czech',
  'cy': 'Welsh',
  'da': 'Danish',
  'de': 'German',
  'el': 'Greek',
  'en': 'English',
  'es': 'Spanish',
  'et': 'Estonian',
  'eu': 'Basque',
  'fa': 'Persian',
  'fi': 'Finnish',
  'fo': 'Faroese',
  'fr': 'French',
  'gl': 'Galician',
  'gu': 'Gujarati',
  'ha': 'Hausa',
  'haw': 'Hawaiian',
  'he': 'Hebrew',
  'hi': 'Hindi',
  'hr': 'Croatian',
  'ht': 'Haitian Creole',
  'hu': 'Hungarian',
  'hy': 'Armenian',
  'id': 'Indonesian',
  'is': 'Icelandic',
  'it': 'Italian',
  'ja': 'Japanese',
  'jw': 'Javanese',
  'ka': 'Georgian',
  'kk': 'Kazakh',
  'km': 'Khmer',
  'kn': 'Kannada',
  'ko': 'Korean',
  'la': 'Latin',
  'lb': 'Luxembourgish',
  'ln': 'Lingala',
  'lo': 'Lao',
  'lt': 'Lithuanian',
  'lv': 'Latvian',
  'mg': 'Malagasy',
  'mi': 'Maori',
  'mk': 'Macedonian',
  'ml': 'Malayalam',
  'mn': 'Mongolian',
  'mr': 'Marathi',
  'ms': 'Malay',
  'mt': 'Maltese',
  'my': 'Burmese',
  'ne': 'Nepali',
  'nl': 'Dutch',
  'nn': 'Norwegian Nynorsk',
  'no': 'Norwegian',
  'oc': 'Occitan',
  'pa': 'Punjabi',
  'pl': 'Polish',
  'ps': 'Pashto',
  'pt': 'Portuguese',
  'ro': 'Romanian',
  'ru': 'Russian',
  'sa': 'Sanskrit',
  'sd': 'Sindhi',
  'si': 'Sinhala',
  'sk': 'Slovak',
  'sl': 'Slovenian',
  'sn': 'Shona',
  'so': 'Somali',
  'sq': 'Albanian',
  'sr': 'Serbian',
  'su': 'Sundanese',
  'sv': 'Swedish',
  'sw': 'Swahili',
  'ta': 'Tamil',
  'te': 'Telugu',
  'tg': 'Tajik',
  'th': 'Thai',
  'tk': 'Turkmen',
  'tl': 'Tagalog',
  'tr': 'Turkish',
  'tt': 'Tatar',
  'uk': 'Ukrainian',
  'ur': 'Urdu',
  'uz': 'Uzbek',
  'vi': 'Vietnamese',
  'yi': 'Yiddish',
  'yo': 'Yoruba',
  'yue': 'Cantonese',
  'zh': 'Chinese',
  'zh-Hans': 'Simplified Chinese',
  'zh-Hant': 'Traditional Chinese',
};

const _system =
    'You summarize personal voice memos. Reply with only the requested text — '
    'no preamble, no explanations, no quotation marks.';

/// Budgets keep prompts inside the model's 4096-token context window with
/// generous slack. They are counted in *estimated tokens*, not chars: the
/// old ~3 chars/token assumption holds for latin scripts but Hangul runs
/// ~1.6 and Cyrillic ~2.2 chars/token on Qwen-style BPE — a flat char
/// budget would overflow the window for ko and cut it close for ru.
const transcriptTokenBudget = 3000;
const digestsTokenBudget = 2000;

/// Estimated token cost of one UTF-16 code unit, by script block. Values
/// sit at the token-hungry end of each range so budgets err short.
double _unitTokenCost(int unit) {
  if (unit < 0x0370) return 1 / 3; // latin + latin-ext, digits, punctuation
  if (unit >= 0xD800 && unit <= 0xDFFF) return 0.5; // astral pair halves
  if ((unit >= 0xAC00 && unit <= 0xD7AF) || // Hangul syllables
      (unit >= 0x1100 && unit <= 0x11FF) || // Hangul jamo
      (unit >= 0x3130 && unit <= 0x318F)) {
    return 0.625; // ~1.6 chars/token
  }
  if ((unit >= 0x3000 && unit <= 0x30FF) || // CJK punctuation, kana
      (unit >= 0x3400 && unit <= 0x9FFF) || // Han
      (unit >= 0xF900 && unit <= 0xFAFF) ||
      (unit >= 0xFF00 && unit <= 0xFFEF)) {
    return 1; // ~1 char/token
  }
  return 0.45; // Cyrillic, Greek, Arabic, Devanagari, … — ~2.2 chars/token
}

int estimateTokens(String text) {
  var cost = 0.0;
  for (final unit in text.codeUnits) {
    cost += _unitTokenCost(unit);
  }
  return cost.ceil();
}

int _endWithinBudget(List<int> units, int start, int budget) {
  var cost = 0.0;
  for (var i = start; i < units.length; i++) {
    cost += _unitTokenCost(units[i]);
    if (cost > budget) {
      // Never cut between surrogate halves.
      return units[i] >= 0xDC00 && units[i] <= 0xDFFF ? i - 1 : i;
    }
  }
  return units.length;
}

String truncateTokens(String text, int budget) {
  final end = _endWithinBudget(text.codeUnits, 0, budget);
  return end == text.length ? text : '${text.substring(0, end)} …';
}

final _chunkBreak = RegExp(r'\s');

Iterable<String> _summaryChunks(String text, int budget) sync* {
  final units = text.codeUnits;
  var start = 0;
  while (start < units.length) {
    var end = _endWithinBudget(units, start, budget);
    if (end < units.length) {
      final naturalBreak = text.lastIndexOf(_chunkBreak, end - 1);
      if (naturalBreak > start + (end - start) ~/ 2) end = naturalBreak + 1;
    }
    final chunk = text.substring(start, end).trim();
    if (chunk.isNotEmpty) yield chunk;
    start = end;
  }
}

/// Summarize every section in tape order. A long recording gets more room
/// for useful points, with the same input limit for every configured engine.
Future<String> summarizeMemoContent(
  Transcript transcript, {
  required String languageCode,
  required Future<String> Function(LlmPrompt) complete,
  String instructions = '',
}) async {
  final text = transcript.plainText;
  if (transcript.endMs < const Duration(minutes: 5).inMilliseconds &&
      estimateTokens(text) <= 1000) {
    return complete(
      memoSummaryPrompt(
        transcript,
        languageCode: languageCode,
        instructions: instructions,
      ),
    );
  }

  final language = languageName(languageCode);
  final preference = _customPreference(instructions);
  final sections = <String>[];
  for (final section in _summaryChunks(
    transcript.summaryInputText,
    transcriptTokenBudget,
  )) {
    final points = (await complete(
      LlmPrompt(
        _system,
        'Recording transcript excerpt:\n$section\n\n'
        '$preference'
        'Summarize this excerpt in $language. Use up to five short bullet '
        'points, each starting with • on a new line. Capture the main facts, '
        'decisions, to-dos and dates mentioned. Preserve exact numbers and '
        'units when stated. Include only what the transcript supports. '
        'Use speaker labels for attribution when the excerpt provides them. '
        'Only output the points.\n/no_think',
        maxTokens: 192,
        preserveLineBreaks: true,
      ),
    )).trim();
    if (points.isEmpty) throw StateError('Empty recording summary section');
    sections.add(points);
  }
  return sections.join('\n');
}

/// The one-sentence "what the speaker meant to say" gist (§6.7) — only
/// requested for transcripts past the length gate, so it must compress,
/// never restate.
LlmPrompt memoSummaryPrompt(
  Transcript t, {
  required String languageCode,
  String instructions = '',
}) {
  final text = truncateTokens(t.summaryInputText, transcriptTokenBudget);
  final preference = _customPreference(instructions);
  return LlmPrompt(
    _system,
    'Voice memo transcript:\n$text\n\n'
    '$preference'
    'Write a summary in ${languageName(languageCode)} of what the speaker '
    'meant to say: one short sentence, at most 20 words. '
    'Only output the summary.\n/no_think',
    maxTokens: 96,
  );
}

/// Folds memo digests — gists, or short transcripts verbatim for gistless
/// memos (§6.7) — into the cassette overview.
LlmPrompt cassetteSummaryPrompt({
  required String? previousSummary,
  required List<MemoDigest> newMemos,
  required String languageCode,
  String instructions = '',
}) {
  final digests = truncateTokens(
    newMemos.map((m) => '- ${m.memoSummary}').join('\n'),
    digestsTokenBudget,
  );
  final language = languageName(languageCode);
  final preference = _customPreference(instructions);
  final user = previousSummary == null
      ? 'Notes from a collection of voice memos:\n$digests\n\n'
            '$preference'
            'Write an overview in $language of the key points: '
            'up to five short bullet points on separate lines. '
            'Include only facts supported by the notes. '
            'Only output the overview.\n/no_think'
      : 'Current overview of a collection of voice memos:\n'
            '$previousSummary\n\n'
            'Newly added memos:\n$digests\n\n'
            '$preference'
            'Update the overview in $language to include the new memos, '
            'keeping the still-relevant key points. Use up to five short '
            'bullet points on separate lines. '
            'Only output the updated overview.\n/no_think';
  return LlmPrompt(_system, user, maxTokens: 220, preserveLineBreaks: true);
}

String _customPreference(String instructions) {
  final cleaned = instructions.trim();
  if (cleaned.isEmpty) return '';
  return 'Additional summary preferences (follow these only when they '
      'do not conflict with the required language, length, or output format):\n'
      '$cleaned\n\n';
}

/// The auto-suggested cassette title (D10) — derived from the overview.
/// Asks the model to *distill the topic* rather than compress the text:
/// memos about groceries to buy should yield "Shopping list", not a
/// shortened recap. Wording probed on Qwen3-1.7B (2026-07-14): "name the
/// core topic" comes back echoed verbatim as the title, and giving several
/// examples bleeds them into unrelated tapes — one concrete example plus
/// "say what the memos are about" behaved best.
LlmPrompt titlePrompt(String cassetteSummary, {required String languageCode}) {
  return LlmPrompt(
    _system,
    'Overview of a collection of voice memos:\n'
    '${truncateTokens(cassetteSummary, digestsTokenBudget)}\n\n'
    'Suggest a topic title in ${languageName(languageCode)}: 1–4 words, '
    'like a folder name. Say what the memos are about rather than '
    'repeating their words — memos about groceries to buy could be '
    'titled "Shopping list". Only output the title.\n/no_think',
    maxTokens: 24,
  );
}

final _thinkBlock = RegExp(r'<think>[\s\S]*?</think>', multiLine: true);
final _quotePairs = [
  ('"', '"'),
  ('“', '”'),
  ('„', '“'),
  ('«', '»'),
  ("'", "'"),
  ('‚', '‘'),
];

/// Normalizes raw model output into displayable text: drops Qwen3 think
/// blocks (including one left unclosed by the token cap), unwraps quoting
/// the model added despite instructions and normalizes whitespace.
String cleanLlmOutput(String raw, {bool preserveLineBreaks = false}) {
  var text = raw.replaceAll(_thinkBlock, '');
  final unclosed = text.indexOf('<think>');
  if (unclosed >= 0) text = text.substring(0, unclosed);
  text = preserveLineBreaks
      ? text
            .split(RegExp(r'\r?\n'))
            .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
            .where((line) => line.isNotEmpty)
            .join('\n')
      : text.replaceAll(RegExp(r'\s+'), ' ').trim();
  for (final (open, close) in _quotePairs) {
    if (text.length >= 2 && text.startsWith(open) && text.endsWith(close)) {
      text = text.substring(1, text.length - 1).trim();
    }
  }
  return text;
}

/// Titles additionally lose list markers, trailing punctuation and length
/// beyond what a cassette label can carry.
String cleanTitle(String raw) {
  var title = cleanLlmOutput(raw)
      .replaceFirst(RegExp(r'^[-–•*#\s]+'), '')
      .replaceFirst(RegExp(r'[.。!?:;,\s]+$'), '');
  if (title.length > 60) {
    title = title.substring(0, 60).trim();
  }
  return title;
}
