import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../../../domain/models.dart';
import '../../../domain/speaker_turns.dart';
import '../../audio/pcm_decoder.dart';
import '../transcription_provider.dart';
import 'speaker_models.dart';

abstract interface class SpeakerAnalyzer {
  bool get ready;
  Future<Transcript> separate(
    AudioRef audio,
    Transcript source,
    CancelToken cancel,
  );
}

class LocalSpeakerAnalyzer implements SpeakerAnalyzer {
  const LocalSpeakerAnalyzer(this._models, this._decoder);

  final SpeakerModels _models;
  final PcmDecoder _decoder;

  @override
  bool get ready => _models.ready;

  @override
  Future<Transcript> separate(
    AudioRef audio,
    Transcript source,
    CancelToken cancel,
  ) async {
    if (source.isEmpty) return source;
    if (!ready) return source.withSpeakerFailure();
    final segmentation = _models.fileOf(SpeakerModels.segmentation).path;
    final embedding = _models.fileOf(SpeakerModels.embedding).path;
    final directory = await Directory.systemTemp.createTemp('dk_pcm_speakers_');
    final flag = calloc<Int32>();
    var released = false;
    cancel.addListener(() {
      if (!released) flag.value = 1;
    });
    try {
      if (cancel.isCancelled) throw const TranscriptionCancelled();
      final path = '${directory.path}/speech.f32';
      await _decoder.decodeToF32(audio.filePath, path);
      if (cancel.isCancelled) throw const TranscriptionCancelled();
      final flagAddress = flag.address;
      final regions = await Isolate.run(
        () => _readRegions(path, segmentation, embedding, flagAddress),
      );
      if (cancel.isCancelled) throw const TranscriptionCancelled();
      return assignSpeakerTurns(source, regions);
    } finally {
      released = true;
      calloc.free(flag);
      await directory.delete(recursive: true);
    }
  }
}

List<SpeakerRegion> nativeSpeakerRegions(
  Float32List samples, {
  required String segmentation,
  required String embedding,
  required bool Function() cancelled,
  String? libraryDirectory,
}) {
  if (samples.isEmpty || cancelled()) return const [];
  sherpa.initBindings(libraryDirectory);
  final engine = sherpa.OfflineSpeakerDiarization(
    sherpa.OfflineSpeakerDiarizationConfig(
      segmentation: sherpa.OfflineSpeakerSegmentationModelConfig(
        pyannote: sherpa.OfflineSpeakerSegmentationPyannoteModelConfig(
          model: segmentation,
        ),
        numThreads: 2,
        debug: false,
      ),
      embedding: sherpa.SpeakerEmbeddingExtractorConfig(
        model: embedding,
        numThreads: 2,
        debug: false,
      ),
      minDurationOn: 0.6,
    ),
  );
  try {
    final regions = engine.processWithCallback(
      samples: samples,
      callback: (_, _) => cancelled() ? 1 : 0,
    );
    return [
      for (final region in regions)
        if (region.start.isFinite && region.end.isFinite && region.speaker >= 0)
          SpeakerRegion(
            (region.start * 1000).round(),
            (region.end * 1000).round(),
            region.speaker,
          ),
    ];
  } finally {
    engine.free();
  }
}

List<SpeakerRegion> _readRegions(
  String path,
  String segmentation,
  String embedding,
  int flagAddress,
) {
  final bytes = File(path).readAsBytesSync();
  if (bytes.lengthInBytes % 4 != 0) {
    throw const FormatException('Invalid speech PCM');
  }
  final flag = Pointer<Int32>.fromAddress(flagAddress);
  return nativeSpeakerRegions(
    Float32List.view(
      bytes.buffer,
      bytes.offsetInBytes,
      bytes.lengthInBytes ~/ 4,
    ),
    segmentation: segmentation,
    embedding: embedding,
    cancelled: () => flag.value != 0,
  );
}
