// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get separateSpeakers => 'Separate speakers';

  @override
  String get speakerDetectionDescription =>
      'Analyze voices locally in new recordings';

  @override
  String get speakerModelsDownload =>
      'Download 35 MB of models to separate voices on this phone.';

  @override
  String get speakerModelsFailed =>
      'The speaker models could not be downloaded. Try again.';

  @override
  String get separatingSpeakers => 'Separating speakers…';

  @override
  String get speakerAnalysisFailed =>
      'Speaker separation is unavailable for this note. Try again from the note menu.';

  @override
  String get speakerRename => 'Rename speaker';

  @override
  String get untitledCassette => 'Untitled cassette';

  @override
  String get rename => 'Rename';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'CANCEL';

  @override
  String get save => 'SAVE';

  @override
  String get deleteAction => 'DELETE';

  @override
  String get ok => 'OK';

  @override
  String get back => 'Back';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get homeEmpty => 'No cassettes yet.\nPress + to start a new tape.';

  @override
  String get newCassette => 'New cassette';

  @override
  String get renameCassetteTitle => 'RENAME CASSETTE';

  @override
  String get cassetteNameHint => 'Cassette name';

  @override
  String get deleteCassetteTitle => 'DELETE CASSETTE?';

  @override
  String deleteCassetteBody(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memos',
      one: '1 memo',
    );
    return '\"$label\" and its $_temp0 will be deleted. This cannot be undone.';
  }

  @override
  String memoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memos',
      one: '1 memo',
    );
    return '$_temp0';
  }

  @override
  String get cardEmptyMeta => 'empty · press to open';

  @override
  String cardMetaNaming(String memos) {
    return '$memos · naming itself…';
  }

  @override
  String cardMetaUpdated(String memos, String date) {
    return '$memos · $date';
  }

  @override
  String cardSemantics(String label, String memos) {
    return '$label, $memos';
  }

  @override
  String todayAt(String time) {
    return 'today $time';
  }

  @override
  String get yesterday => 'yesterday';

  @override
  String get deleteCassette => 'Delete cassette';

  @override
  String get blankTape => 'A blank tape.\nPress the red key to record.';

  @override
  String get emptyTape => 'EMPTY TAPE';

  @override
  String memoCounter(int n, int total) {
    return 'MEMO $n / $total';
  }

  @override
  String recordingMemo(int n) {
    return 'RECORDING MEMO $n';
  }

  @override
  String get summaryPlaceholder =>
      'The cassette summary appears once memos are transcribed.';

  @override
  String get back15 => 'Back 15 seconds';

  @override
  String get forward15 => 'Forward 15 seconds';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get recordNewMemo => 'Record a new memo';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get micPermissionNeeded =>
      'Microphone permission is required to record.';

  @override
  String get recordingFailed =>
      'Couldn\'t start recording — the microphone may be in use.';

  @override
  String get playbackError =>
      'Playback failed — the audio file may be missing or damaged.';

  @override
  String missingAudio(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Audio for $count memos is missing on this device.',
      one: 'Audio for 1 memo is missing on this device.',
    );
    return '$_temp0';
  }

  @override
  String get deleteMemoTitle => 'DELETE MEMO?';

  @override
  String deleteMemoBody(int n) {
    return 'Memo $n will be removed and the tape closes the gap. This cannot be undone.';
  }

  @override
  String get timelineLabel => 'Tape timeline';

  @override
  String timelinePosition(String position, String total) {
    return '$position of $total';
  }

  @override
  String get noSpeech => '(no speech)';

  @override
  String get transcriptionFailedRetry =>
      'transcription failed — tap to retry (the audio still plays)';

  @override
  String get queuedForTranscription => 'queued for transcription…';

  @override
  String get waitingForModel =>
      'waiting for the transcription model — download it in Settings';

  @override
  String memoDivider(int n, String date) {
    return 'Memo $n — $date';
  }

  @override
  String get summarizing => 'summarising…';

  @override
  String get summaryFailedRetry => 'summary failed — tap to retry';

  @override
  String get transcribing => 'transcribing…';

  @override
  String get settingsTitle => 'SETTINGS';

  @override
  String get groupLanguage => 'Language';

  @override
  String get transcriptionLanguage => 'Transcription language';

  @override
  String get autoDetectValue =>
      'Auto-detect — each memo keeps its own language';

  @override
  String get autoDetectOption => 'Auto-detect (per memo)';

  @override
  String get transcriptionLanguageTitle => 'TRANSCRIPTION LANGUAGE';

  @override
  String get groupPlayback => 'Playback';

  @override
  String get boundaryChime => 'Boundary chime';

  @override
  String get boundaryChimeDesc =>
      'A soft cue as the tape rolls into the next memo. Off = fully seamless.';

  @override
  String get groupIntelligence => 'On-device intelligence';

  @override
  String get transcriptionModel => 'Transcription model';

  @override
  String get summaryModel => 'Summary model';

  @override
  String get summariesOffOption => 'No summaries';

  @override
  String get summariesOffDesc =>
      'Memos are only transcribed — no gists, overviews or suggested titles.';

  @override
  String get whisperSmallDesc => 'Recommended — best size/quality balance.';

  @override
  String get whisperSmallDescCapable =>
      'Lighter and faster — less accurate, especially on noisy recordings.';

  @override
  String get whisperLargeDesc =>
      'Higher accuracy; needs a capable device (~2.5 GB RAM while transcribing).';

  @override
  String get whisperLargeDescCapable =>
      'Recommended — much more accurate, especially in noise (~2.5 GB RAM while transcribing).';

  @override
  String get whisperFullLargeDesc =>
      'Maximum accuracy — 2.9 GiB download; 8 GB RAM recommended.';

  @override
  String get whisperFullLargeDescBlocked =>
      '2.9 GiB download — this device needs about 8 GB RAM to run it.';

  @override
  String get llmDefaultDesc => 'Recommended — compact multilingual summaries.';

  @override
  String get llm4bDesc =>
      'Higher-quality summaries & titles; needs a capable device (~3 GB RAM while summarizing).';

  @override
  String get summariesOffValue => 'No summaries · tap to set up';

  @override
  String modelInstalled(String label, String size) {
    return '$label · $size — installed, tap to manage';
  }

  @override
  String modelDownloading(String label, int pct) {
    return '$label — downloading $pct %';
  }

  @override
  String modelPaused(String label, int pct) {
    return '$label — download paused at $pct %';
  }

  @override
  String modelNotDownloaded(String label) {
    return '$label — not downloaded yet · tap to set up';
  }

  @override
  String get groupAppearance => 'Appearance';

  @override
  String get themeRow => 'Theme';

  @override
  String get themeTitle => 'THEME';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get groupYourData => 'Your data';

  @override
  String get backupExport => 'Export & import';

  @override
  String get backupExportDesc =>
      'Take your cassettes with you — audio, transcripts and summaries — or bring them back';

  @override
  String get aboutPrivacy => 'About & privacy';

  @override
  String get aboutPrivacyDesc => 'Audio never leaves this device';

  @override
  String get aboutTitle => 'ABOUT & PRIVACY';

  @override
  String get aboutBody =>
      'You can transcribe and summarise on your device. If you choose a cloud provider in Settings, Gemini receives audio for transcription. Gemini or ChatGPT receives transcript text for summaries.';

  @override
  String get aboutOpenSource => 'Diktafon Pro is free and open source:';

  @override
  String get aboutPrivacyPolicy => 'Privacy policy';

  @override
  String get modelPickerTranscriptionTitle => 'TRANSCRIPTION MODEL';

  @override
  String get modelPickerSummaryTitle => 'SUMMARY MODEL';

  @override
  String pickerInstalled(String size) {
    return 'installed · $size';
  }

  @override
  String pickerDownloading(int pct) {
    return 'downloading $pct % — tap to pause';
  }

  @override
  String pickerPaused(int pct) {
    return 'paused at $pct % — tap to resume';
  }

  @override
  String pickerDownload(String size) {
    return 'download · $size';
  }

  @override
  String needsRam(int gb) {
    return 'needs ≥ $gb GB RAM';
  }

  @override
  String storageNote(int mb) {
    return 'Runs on this device only. Storage used by models: $mb MB.';
  }

  @override
  String get deleteModelTooltip => 'Delete model file';

  @override
  String modelReadyTranscribe(String label) {
    return '$label is ready — transcribing waiting memos.';
  }

  @override
  String modelReadySummarize(String label) {
    return '$label is ready — summarising waiting memos.';
  }

  @override
  String downloadFailed(String label) {
    return 'Download of $label failed — check your connection and try again.';
  }

  @override
  String get firstRunWelcome => 'Welcome to Diktafon Pro';

  @override
  String get firstRunIntro =>
      'You can transcribe and summarise on your device. If you choose a cloud provider in Settings, Gemini receives audio for transcription. Gemini or ChatGPT receives transcript text for summaries.';

  @override
  String get firstRunSetupHeader => 'First-time setup';

  @override
  String get allowMicRow => 'Allow microphone';

  @override
  String get micTapToGrant => 'Tap to grant access';

  @override
  String get rowMicrophone => 'Microphone';

  @override
  String get accessGranted => 'Access granted';

  @override
  String get micDeniedRetry =>
      'Not granted — tap to ask again, or allow the microphone in the system settings';

  @override
  String get rowTranscription => 'Transcription';

  @override
  String get rowSummaries => 'Summaries';

  @override
  String provisionReady(String label, String size) {
    return '$label · $size · ready';
  }

  @override
  String provisionDownloading(String label, String size, int pct) {
    return '$label · $size · downloading — $pct %';
  }

  @override
  String provisionPaused(String label, String size, int pct) {
    return '$label · $size · paused — $pct %';
  }

  @override
  String get provisionChoose => 'tap to choose a model to download';

  @override
  String get downloadsFinishInBackground =>
      'Downloads finish in the background.';

  @override
  String get startRecordingKey => 'START RECORDING';

  @override
  String get backupTitle => 'EXPORT & IMPORT';

  @override
  String get backupIntro =>
      'Your device\'s own backup covers the cassette list, transcripts and summaries automatically. Audio recordings are large — take them with you explicitly: an export packs the audio, transcripts and summaries of a cassette into one .zip archive, and importing an archive brings them back. Nothing is uploaded by Diktafon Pro.';

  @override
  String get groupExport => 'Export';

  @override
  String get exportAll => 'Export all cassettes';

  @override
  String get exportAllDesc => 'Everything, into one archive file';

  @override
  String get exporting => 'Exporting…';

  @override
  String exportedTo(String path) {
    return 'Exported to $path.';
  }

  @override
  String exportedAllTo(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count cassettes to $path.',
      one: 'Exported 1 cassette to $path.',
    );
    return '$_temp0';
  }

  @override
  String exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get groupImport => 'Import';

  @override
  String get importArchive => 'Import an archive';

  @override
  String get importArchiveDesc => 'Add cassettes from an earlier export';

  @override
  String get importing => 'Importing…';

  @override
  String get importAudio => 'Import audio';

  @override
  String get importingAudio => 'Importing audio…';

  @override
  String importedAudioFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count audio memos. Transcription starts automatically.',
      one: 'Added 1 audio memo. Transcription starts automatically.',
    );
    return '$_temp0';
  }

  @override
  String localAudioImportFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count audio files could not be imported.',
      one: '1 audio file could not be imported.',
    );
    return '$_temp0';
  }

  @override
  String localAudioTranscriptionFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count audio memos were imported, but their transcriptions could not be queued.',
      one:
          '1 audio memo was imported, but its transcription could not be queued.',
    );
    return '$_temp0';
  }

  @override
  String get importDialogTitle => 'IMPORT CASSETTES?';

  @override
  String get importDialogBody =>
      'The cassettes in the archive are added next to the ones you have — nothing is deleted or changed. Importing a cassette that is already here creates a second copy, which you can delete by hand. Memos missing a transcript or summary are processed after the import.';

  @override
  String get importAction => 'IMPORT';

  @override
  String importedResult(int cassettes, int memos) {
    String _temp0 = intl.Intl.pluralLogic(
      memos,
      locale: localeName,
      other: '$memos memos',
      one: '1 memo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      memos,
      locale: localeName,
      other: '$memos memos',
      one: '1 memo',
    );
    String _temp2 = intl.Intl.pluralLogic(
      cassettes,
      locale: localeName,
      other: 'Imported $cassettes cassettes with $_temp0.',
      one: 'Imported 1 cassette with $_temp1.',
    );
    return '$_temp2';
  }

  @override
  String importFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cassettes could not be imported.',
      one: '1 cassette could not be imported.',
    );
    return '$_temp0';
  }

  @override
  String get importNothingFound => 'No cassettes found in that archive.';

  @override
  String importFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String exportNote(String date) {
    return 'Exported from Diktafon Pro on $date.';
  }

  @override
  String get exportSummaryHeading => 'Summary';

  @override
  String get exportNotTranscribed => '(not transcribed)';

  @override
  String get openSystemSettings => 'SETTINGS';

  @override
  String get changeColor => 'Change colour';

  @override
  String get retranscribe => 'Re-transcribe';

  @override
  String get retranscribeTitle => 'RE-TRANSCRIBE CASSETTE?';

  @override
  String retranscribeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count memos',
      one: 'The memo',
    );
    return '$_temp0 will be transcribed again with the current models and the summary will be rebuilt. Existing transcripts and summaries are replaced, including any manual corrections. This can take a while.';
  }

  @override
  String get retranscribeAction => 'RE-TRANSCRIBE';

  @override
  String get colorPickerTitle => 'CASSETTE COLOUR';

  @override
  String colorSwatch(int n) {
    return 'Colour $n';
  }

  @override
  String get copyTranscript => 'Copy transcription';

  @override
  String get editTranscript => 'Edit transcription';

  @override
  String get editTranscriptTitle => 'EDIT TRANSCRIPTION';

  @override
  String get transcriptCopied => 'Transcription copied.';

  @override
  String get deleteMemo => 'Delete memo';

  @override
  String get memoActions => 'Memo actions';

  @override
  String notifDownloading(String label) {
    return 'Downloading $label';
  }

  @override
  String notifModelInstalled(String label) {
    return '$label installed';
  }

  @override
  String get notifTranscriptionCompleted => 'Transcription finished';

  @override
  String get notifTranscriptionCompletedBody =>
      'Your audio transcription is ready in Diktafon Pro.';

  @override
  String get notifSummaryCompleted => 'Summary finished';

  @override
  String get notifSummaryCompletedBody =>
      'Your audio summary is ready in Diktafon Pro.';

  @override
  String get notifRecording => 'Recording memo';

  @override
  String get notifRecordingChannel => 'Recording';

  @override
  String get insufficientModelStorage =>
      'Not enough free storage to download this model. Free space and try again.';

  @override
  String get downloadNotificationsPermissionRequired =>
      'Allow notifications so model downloads can continue in the background.';

  @override
  String get importAudioTooltip => 'Import audio into this cassette';

  @override
  String get localSummaryInstructionsGroup => 'Local summary instructions';

  @override
  String get localSummaryInstructionsHint =>
      'For example: focus on decisions, tasks and deadlines.';

  @override
  String get localSummaryInstructionsPrivacy =>
      'These instructions stay on this device and are never sent to Gemini or ChatGPT.';

  @override
  String get localSummarySaveFailed =>
      'Could not save local summary instructions.';

  @override
  String get localSummaryInstructionsTitle => 'Your summary instructions';

  @override
  String llmModelDetails(String quantization, String license, int ram) {
    return '$quantization · $license · estimated minimum RAM: $ram GB';
  }

  @override
  String llmModelNeedsRam(String size, int ram) {
    return 'download $size · estimated minimum RAM: $ram GB';
  }

  @override
  String get notificationCenterTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications yet';

  @override
  String get activityInProgress => 'In progress';

  @override
  String get activityCompleted => 'Completed';

  @override
  String get activityPaused => 'Paused';

  @override
  String get activityFailed => 'Failed';

  @override
  String get progressUploadGemini => 'Uploading audio to Gemini';

  @override
  String get progressProcessingGemini => 'Processing with Gemini';

  @override
  String cassetteReadyCount(int ready, int total) {
    return '$ready/$total ready';
  }
}
