import '../model_manager.dart';
import '../transcription_provider.dart';

class SpeakerModel implements ModelSpec {
  const SpeakerModel(
    this.tier,
    this.fileName,
    this.sizeBytes,
    this.sha256Hex,
    this.source,
  );

  @override
  final String tier;
  @override
  final String fileName;
  @override
  final int sizeBytes;
  @override
  final String sha256Hex;
  final String source;

  @override
  String get label => fileName;
  @override
  String get description => '';
  @override
  bool get listed => false;
  @override
  String get sizeLabel => '${(sizeBytes / (1024 * 1024)).round()} MB';
  @override
  Uri get url => Uri.parse(source);
}

class SpeakerModels extends ModelManager<SpeakerModel> {
  SpeakerModels(super.dir) : super(catalog: const [segmentation, embedding]);

  static const segmentation = SpeakerModel(
    'speaker-segmentation',
    'pyannote-segmentation-3.0.onnx',
    5992778,
    'fed22097bca974bad329a930b60865703766ff89f05fa09060bf6fd44e92e319',
    'https://huggingface.co/csukuangfj/sherpa-onnx-pyannote-segmentation-3-0/resolve/340b52f1f5cd12d45a30fa284691417eaad2ff92/model.onnx',
  );
  static const embedding = SpeakerModel(
    'speaker-embedding',
    'campplus-speaker.onnx',
    28281165,
    '53cab20ba8f2eb2f6e2d89ecc18e88ef3222169b61b4419cbc13666744a4574b',
    'https://github.com/k2-fsa/sherpa-onnx/releases/download/speaker-recongition-models/3dspeaker_speech_campplus_sv_zh_en_16k-common_advanced.onnx',
  );

  bool get ready =>
      catalog.every((model) => statusOf(model) == ModelStatus.ready);

  Future<void> prepare({ProgressSink? onProgress}) async {
    var completed = 0;
    final total = segmentation.sizeBytes + embedding.sizeBytes;
    for (final model in catalog) {
      await download(
        model,
        onProgress: (progress) =>
            onProgress?.call((completed + progress * model.sizeBytes) / total),
      );
      completed += model.sizeBytes;
      onProgress?.call(completed / total);
    }
  }
}
