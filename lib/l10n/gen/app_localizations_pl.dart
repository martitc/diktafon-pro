// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get separateSpeakers => 'Rozdziel rozmówców';

  @override
  String get speakerDetectionDescription =>
      'Analizuj głosy w nowych nagraniach na urządzeniu';

  @override
  String get speakerModelsDownload =>
      'Pobierz 35 MB modeli, by rozróżniać głosy na tym telefonie.';

  @override
  String get speakerModelsFailed =>
      'Nie udało się pobrać modeli głosów. Spróbuj ponownie.';

  @override
  String get separatingSpeakers => 'Rozdzielanie rozmówców…';

  @override
  String get speakerAnalysisFailed =>
      'Nie udało się rozróżnić głosów w tej notatce. Spróbuj ponownie z jej menu.';

  @override
  String get speakerRename => 'Zmień nazwę rozmówcy';

  @override
  String get untitledCassette => 'Kaseta bez nazwy';

  @override
  String get rename => 'Zmień nazwę';

  @override
  String get delete => 'Usuń';

  @override
  String get cancel => 'ANULUJ';

  @override
  String get save => 'ZAPISZ';

  @override
  String get deleteAction => 'USUŃ';

  @override
  String get ok => 'OK';

  @override
  String get back => 'Wstecz';

  @override
  String get settingsTooltip => 'Ustawienia';

  @override
  String get homeEmpty =>
      'Nie ma jeszcze kaset.\nNaciśnij +, aby zacząć nową taśmę.';

  @override
  String get newCassette => 'Nowa kaseta';

  @override
  String get renameCassetteTitle => 'ZMIEŃ NAZWĘ KASETY';

  @override
  String get cassetteNameHint => 'Nazwa kasety';

  @override
  String get deleteCassetteTitle => 'USUNĄĆ KASETĘ?';

  @override
  String deleteCassetteBody(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nagrania',
      many: '$count nagrań',
      few: '$count nagrania',
      one: '1 nagranie',
    );
    return '„$label” i $_temp0 zostaną usunięte. Tego nie da się cofnąć.';
  }

  @override
  String memoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nagrania',
      many: '$count nagrań',
      few: '$count nagrania',
      one: '1 nagranie',
    );
    return '$_temp0';
  }

  @override
  String get cardEmptyMeta => 'pusta · naciśnij, aby otworzyć';

  @override
  String cardMetaNaming(String memos) {
    return '$memos · sama się nazywa…';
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
    return 'dziś $time';
  }

  @override
  String get yesterday => 'wczoraj';

  @override
  String get deleteCassette => 'Usuń kasetę';

  @override
  String get blankTape =>
      'Czysta taśma.\nNaciśnij czerwony klawisz, aby nagrywać.';

  @override
  String get emptyTape => 'PUSTA TAŚMA';

  @override
  String memoCounter(int n, int total) {
    return 'NAGRANIE $n / $total';
  }

  @override
  String recordingMemo(int n) {
    return 'TRWA NAGRANIE $n';
  }

  @override
  String get summaryPlaceholder =>
      'Podsumowanie kasety pojawi się po transkrypcji nagrań.';

  @override
  String get back15 => '15 sekund wstecz';

  @override
  String get forward15 => '15 sekund naprzód';

  @override
  String get play => 'Odtwórz';

  @override
  String get pause => 'Wstrzymaj';

  @override
  String get recordNewMemo => 'Nagraj nowe nagranie';

  @override
  String get stopRecording => 'Zatrzymaj nagrywanie';

  @override
  String get micPermissionNeeded =>
      'Do nagrywania potrzebny jest dostęp do mikrofonu.';

  @override
  String get recordingFailed =>
      'Nie udało się rozpocząć nagrywania — mikrofon może być zajęty.';

  @override
  String get playbackError =>
      'Odtwarzanie nie powiodło się — plik audio może być uszkodzony lub go brakuje.';

  @override
  String missingAudio(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na tym urządzeniu brakuje dźwięku $count nagrania.',
      many: 'Na tym urządzeniu brakuje dźwięku $count nagrań.',
      few: 'Na tym urządzeniu brakuje dźwięku $count nagrań.',
      one: 'Na tym urządzeniu brakuje dźwięku 1 nagrania.',
    );
    return '$_temp0';
  }

  @override
  String get deleteMemoTitle => 'USUNĄĆ NAGRANIE?';

  @override
  String deleteMemoBody(int n) {
    return 'Nagranie $n zostanie usunięte, a taśma się domknie. Tego nie da się cofnąć.';
  }

  @override
  String get timelineLabel => 'Oś taśmy';

  @override
  String timelinePosition(String position, String total) {
    return '$position z $total';
  }

  @override
  String get noSpeech => '(brak mowy)';

  @override
  String get transcriptionFailedRetry =>
      'transkrypcja nie powiodła się — dotknij, aby ponowić (dźwięk nadal gra)';

  @override
  String get queuedForTranscription => 'w kolejce do transkrypcji…';

  @override
  String get waitingForModel =>
      'czeka na model transkrypcji — pobierz go w Ustawieniach';

  @override
  String memoDivider(int n, String date) {
    return 'Nagranie $n — $date';
  }

  @override
  String get summarizing => 'powstaje podsumowanie…';

  @override
  String get summaryFailedRetry =>
      'podsumowanie nie powiodło się — dotknij, aby ponowić';

  @override
  String get transcribing => 'trwa transkrypcja…';

  @override
  String get settingsTitle => 'USTAWIENIA';

  @override
  String get groupLanguage => 'Język';

  @override
  String get transcriptionLanguage => 'Język transkrypcji';

  @override
  String get autoDetectValue =>
      'Automatycznie — każde nagranie zachowuje swój język';

  @override
  String get autoDetectOption => 'Automatycznie (dla każdego nagrania)';

  @override
  String get transcriptionLanguageTitle => 'JĘZYK TRANSKRYPCJI';

  @override
  String get groupPlayback => 'Odtwarzanie';

  @override
  String get boundaryChime => 'Sygnał między nagraniami';

  @override
  String get boundaryChimeDesc =>
      'Delikatny dźwięk, gdy taśma przechodzi do następnego nagrania. Wyłączony = idealnie płynnie.';

  @override
  String get groupIntelligence => 'Inteligencja na urządzeniu';

  @override
  String get transcriptionModel => 'Model transkrypcji';

  @override
  String get summaryModel => 'Model podsumowań';

  @override
  String get summariesOffOption => 'Bez podsumowań';

  @override
  String get summariesOffDesc =>
      'Nagrania są tylko transkrybowane — bez streszczeń, przeglądów kaset i proponowanych tytułów.';

  @override
  String get whisperSmallDesc =>
      'Zalecany — najlepszy stosunek rozmiaru do jakości.';

  @override
  String get whisperSmallDescCapable =>
      'Mniejszy i szybszy — mniej dokładny, zwłaszcza przy hałaśliwych nagraniach.';

  @override
  String get whisperLargeDesc =>
      'Wyższa dokładność; wymaga wydajnego urządzenia (~2,5 GB RAM podczas transkrypcji).';

  @override
  String get whisperLargeDescCapable =>
      'Zalecany — znacznie dokładniejszy, zwłaszcza w hałasie (~2,5 GB RAM podczas transkrypcji).';

  @override
  String get whisperFullLargeDesc =>
      'Najwyższa dokładność — pobieranie 2,9 GiB; zalecane 8 GB RAM.';

  @override
  String get whisperFullLargeDescBlocked =>
      'Pobieranie 2,9 GiB — urządzenie potrzebuje około 8 GB RAM.';

  @override
  String get llmDefaultDesc => 'Zalecany — zwięzłe wielojęzyczne podsumowania.';

  @override
  String get llm4bDesc =>
      'Lepsze podsumowania i tytuły; wymaga wydajnego urządzenia (~3 GB RAM podczas podsumowywania).';

  @override
  String get summariesOffValue => 'Bez podsumowań · dotknij, aby skonfigurować';

  @override
  String modelInstalled(String label, String size) {
    return '$label · $size — zainstalowano, dotknij, aby zarządzać';
  }

  @override
  String modelDownloading(String label, int pct) {
    return '$label — pobieranie $pct %';
  }

  @override
  String modelPaused(String label, int pct) {
    return '$label — pobieranie wstrzymane na $pct %';
  }

  @override
  String modelNotDownloaded(String label) {
    return '$label — jeszcze nie pobrano · dotknij, aby skonfigurować';
  }

  @override
  String get groupAppearance => 'Wygląd';

  @override
  String get themeRow => 'Motyw';

  @override
  String get themeTitle => 'MOTYW';

  @override
  String get themeSystem => 'Systemowy';

  @override
  String get themeLight => 'Jasny';

  @override
  String get themeDark => 'Ciemny';

  @override
  String get groupYourData => 'Twoje dane';

  @override
  String get backupExport => 'Eksport i import';

  @override
  String get backupExportDesc =>
      'Zabierz kasety ze sobą — dźwięk, transkrypcje i podsumowania — albo przywróć je z powrotem';

  @override
  String get aboutPrivacy => 'O aplikacji i prywatność';

  @override
  String get aboutPrivacyDesc => 'Dźwięk nigdy nie opuszcza tego urządzenia';

  @override
  String get aboutTitle => 'O APLIKACJI I PRYWATNOŚĆ';

  @override
  String get aboutBody =>
      'Możesz transkrybować i streszczać nagrania na swoim urządzeniu. Jeśli wybierzesz w ustawieniach usługę chmurową, nagranie trafi do Gemini w celu transkrypcji, a tekst transkrypcji do Gemini lub ChatGPT w celu streszczenia.';

  @override
  String get aboutOpenSource =>
      'Diktafon Pro jest darmowy i ma otwarty kod źródłowy:';

  @override
  String get aboutPrivacyPolicy => 'Polityka prywatności';

  @override
  String get modelPickerTranscriptionTitle => 'MODEL TRANSKRYPCJI';

  @override
  String get modelPickerSummaryTitle => 'MODEL PODSUMOWAŃ';

  @override
  String pickerInstalled(String size) {
    return 'zainstalowano · $size';
  }

  @override
  String pickerDownloading(int pct) {
    return 'pobieranie $pct % — dotknij, aby wstrzymać';
  }

  @override
  String pickerPaused(int pct) {
    return 'wstrzymano na $pct % — dotknij, aby wznowić';
  }

  @override
  String pickerDownload(String size) {
    return 'pobierz · $size';
  }

  @override
  String needsRam(int gb) {
    return 'wymaga ≥ $gb GB RAM';
  }

  @override
  String storageNote(int mb) {
    return 'Działa tylko na tym urządzeniu. Miejsce zajęte przez modele: $mb MB.';
  }

  @override
  String get deleteModelTooltip => 'Usuń plik modelu';

  @override
  String modelReadyTranscribe(String label) {
    return '$label gotowy — transkrybuję czekające nagrania.';
  }

  @override
  String modelReadySummarize(String label) {
    return '$label gotowy — podsumowuję czekające nagrania.';
  }

  @override
  String downloadFailed(String label) {
    return 'Pobieranie modelu $label nie powiodło się — sprawdź połączenie i spróbuj ponownie.';
  }

  @override
  String get firstRunWelcome => 'Witaj w Diktafon Proie';

  @override
  String get firstRunIntro =>
      'Możesz transkrybować i streszczać nagrania na swoim urządzeniu. Jeśli wybierzesz w ustawieniach usługę chmurową, nagranie trafi do Gemini w celu transkrypcji, a tekst transkrypcji do Gemini lub ChatGPT w celu streszczenia.';

  @override
  String get firstRunSetupHeader => 'Konfiguracja początkowa';

  @override
  String get allowMicRow => 'Zezwól na mikrofon';

  @override
  String get micTapToGrant => 'Dotknij, aby przyznać dostęp';

  @override
  String get rowMicrophone => 'Mikrofon';

  @override
  String get accessGranted => 'Dostęp przyznany';

  @override
  String get micDeniedRetry =>
      'Nie przyznano — dotknij, aby zapytać ponownie, albo zezwól na mikrofon w ustawieniach systemu';

  @override
  String get rowTranscription => 'Transkrypcja';

  @override
  String get rowSummaries => 'Podsumowania';

  @override
  String provisionReady(String label, String size) {
    return '$label · $size · gotowy';
  }

  @override
  String provisionDownloading(String label, String size, int pct) {
    return '$label · $size · pobieranie — $pct %';
  }

  @override
  String provisionPaused(String label, String size, int pct) {
    return '$label · $size · wstrzymano — $pct %';
  }

  @override
  String get provisionChoose => 'dotknij, aby wybrać model do pobrania';

  @override
  String get downloadsFinishInBackground => 'Pobieranie dokończy się w tle.';

  @override
  String get startRecordingKey => 'ZACZNIJ NAGRYWAĆ';

  @override
  String get backupTitle => 'EKSPORT I IMPORT';

  @override
  String get backupIntro =>
      'Kopia zapasowa urządzenia sama obejmuje listę kaset, transkrypcje i podsumowania. Nagrania audio są duże — zabierz je jawnie: eksport pakuje dźwięk, transkrypcje i podsumowania kasety do jednego archiwum .zip, a import archiwum przywraca je z powrotem. Diktafon Pro niczego nie wysyła.';

  @override
  String get groupExport => 'Eksport';

  @override
  String get exportAll => 'Eksportuj wszystkie kasety';

  @override
  String get exportAllDesc => 'Wszystko do jednego archiwum';

  @override
  String get exporting => 'Eksportowanie…';

  @override
  String exportedTo(String path) {
    return 'Wyeksportowano do $path.';
  }

  @override
  String exportedAllTo(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wyeksportowano $count kasety do $path.',
      many: 'Wyeksportowano $count kaset do $path.',
      few: 'Wyeksportowano $count kasety do $path.',
      one: 'Wyeksportowano 1 kasetę do $path.',
    );
    return '$_temp0';
  }

  @override
  String exportFailed(String error) {
    return 'Eksport nie powiódł się: $error';
  }

  @override
  String get groupImport => 'Import';

  @override
  String get importArchive => 'Importuj archiwum';

  @override
  String get importArchiveDesc => 'Dodaje kasety z wcześniejszego eksportu';

  @override
  String get importing => 'Importowanie…';

  @override
  String get importAudio => 'Importuj dźwięk';

  @override
  String get importingAudio => 'Importowanie dźwięku…';

  @override
  String importedAudioFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Dodano $count notatki głosowej. Transkrypcja rozpocznie się automatycznie.',
      many:
          'Dodano $count notatek głosowych. Transkrypcja rozpocznie się automatycznie.',
      few:
          'Dodano $count notatki głosowe. Transkrypcja rozpocznie się automatycznie.',
      one:
          'Dodano 1 notatkę głosową. Transkrypcja rozpocznie się automatycznie.',
    );
    return '$_temp0';
  }

  @override
  String localAudioImportFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie udało się zaimportować $count plików audio.',
      one: 'Nie udało się zaimportować 1 pliku audio.',
    );
    return '$_temp0';
  }

  @override
  String localAudioTranscriptionFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Zaimportowano $count notatki głosowej, ale nie udało się dodać jej transkrypcji do kolejki.',
      many:
          'Zaimportowano $count notatek głosowych, ale nie udało się dodać ich transkrypcji do kolejki.',
      few:
          'Zaimportowano $count notatki głosowe, ale nie udało się dodać ich transkrypcji do kolejki.',
      one:
          'Zaimportowano 1 notatkę głosową, ale nie udało się dodać jej transkrypcji do kolejki.',
    );
    return '$_temp0';
  }

  @override
  String get importDialogTitle => 'ZAIMPORTOWAĆ KASETY?';

  @override
  String get importDialogBody =>
      'Kasety z archiwum zostaną dodane obok istniejących — nic nie jest usuwane ani nadpisywane. Import kasety, którą już masz, utworzy drugą kopię; możesz ją ręcznie usunąć. Nagrania bez transkrypcji lub podsumowania zostaną przetworzone po imporcie.';

  @override
  String get importAction => 'IMPORTUJ';

  @override
  String importedResult(int cassettes, int memos) {
    String _temp0 = intl.Intl.pluralLogic(
      memos,
      locale: localeName,
      other: '$memos nagrania',
      many: '$memos nagrań',
      few: '$memos nagrania',
      one: '1 nagranie',
    );
    String _temp1 = intl.Intl.pluralLogic(
      memos,
      locale: localeName,
      other: '$memos nagrania',
      many: '$memos nagrań',
      few: '$memos nagrania',
      one: '1 nagranie',
    );
    String _temp2 = intl.Intl.pluralLogic(
      memos,
      locale: localeName,
      other: '$memos nagrania',
      many: '$memos nagrań',
      few: '$memos nagrania',
      one: '1 nagranie',
    );
    String _temp3 = intl.Intl.pluralLogic(
      memos,
      locale: localeName,
      other: '$memos nagrania',
      many: '$memos nagrań',
      few: '$memos nagrania',
      one: '1 nagranie',
    );
    String _temp4 = intl.Intl.pluralLogic(
      cassettes,
      locale: localeName,
      other: 'Zaimportowano $cassettes kasety i $_temp0.',
      many: 'Zaimportowano $cassettes kaset i $_temp1.',
      few: 'Zaimportowano $cassettes kasety i $_temp2.',
      one: 'Zaimportowano 1 kasetę i $_temp3.',
    );
    return '$_temp4';
  }

  @override
  String importFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie udało się zaimportować $count kasety.',
      many: 'Nie udało się zaimportować $count kaset.',
      few: 'Nie udało się zaimportować $count kaset.',
      one: 'Nie udało się zaimportować 1 kasety.',
    );
    return '$_temp0';
  }

  @override
  String get importNothingFound => 'W tym archiwum nie ma żadnych kaset.';

  @override
  String importFailed(String error) {
    return 'Import nie powiódł się: $error';
  }

  @override
  String exportNote(String date) {
    return 'Wyeksportowano z Diktafon Prou $date.';
  }

  @override
  String get exportSummaryHeading => 'Podsumowanie';

  @override
  String get exportNotTranscribed => '(bez transkrypcji)';

  @override
  String get openSystemSettings => 'USTAWIENIA';

  @override
  String get changeColor => 'Zmień kolor';

  @override
  String get retranscribe => 'Transkrybuj ponownie';

  @override
  String get retranscribeTitle => 'TRANSKRYBOWAĆ KASETĘ PONOWNIE?';

  @override
  String retranscribeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wszystkie $count nagrania zostaną przepisane',
      many: 'Wszystkich $count nagrań zostanie przepisanych',
      few: 'Wszystkie $count nagrania zostaną przepisane',
      one: 'Nagranie zostanie przepisane',
    );
    return '$_temp0 od nowa aktualnymi modelami, a podsumowanie powstanie na nowo. Istniejące transkrypcje i podsumowania zostaną zastąpione, w tym ręczne poprawki. To może chwilę potrwać.';
  }

  @override
  String get retranscribeAction => 'TRANSKRYBUJ';

  @override
  String get colorPickerTitle => 'KOLOR KASETY';

  @override
  String colorSwatch(int n) {
    return 'Kolor $n';
  }

  @override
  String get copyTranscript => 'Kopiuj transkrypcję';

  @override
  String get editTranscript => 'Edytuj transkrypcję';

  @override
  String get editTranscriptTitle => 'EDYTUJ TRANSKRYPCJĘ';

  @override
  String get transcriptCopied => 'Skopiowano transkrypcję.';

  @override
  String get deleteMemo => 'Usuń nagranie';

  @override
  String get memoActions => 'Działania nagrania';

  @override
  String notifDownloading(String label) {
    return 'Pobieranie: $label';
  }

  @override
  String notifModelInstalled(String label) {
    return 'Zainstalowano $label';
  }

  @override
  String get notifTranscriptionCompleted => 'Transkrypcja ukończona';

  @override
  String get notifTranscriptionCompletedBody =>
      'Transkrypcja audio jest gotowa w Diktafon Pro.';

  @override
  String get notifSummaryCompleted => 'Podsumowanie ukończone';

  @override
  String get notifSummaryCompletedBody =>
      'Podsumowanie audio jest gotowe w Diktafon Pro.';

  @override
  String get notifRecording => 'Trwa nagrywanie';

  @override
  String get notifRecordingChannel => 'Nagrywanie';

  @override
  String get insufficientModelStorage =>
      'Za mało wolnego miejsca, aby pobrać ten model. Zwolnij miejsce i spróbuj ponownie.';

  @override
  String get downloadNotificationsPermissionRequired =>
      'Zezwól na powiadomienia, aby pobieranie modeli mogło być kontynuowane w tle.';

  @override
  String get importAudioTooltip => 'Importuj audio do tej kasety';

  @override
  String get localSummaryInstructionsGroup => 'Instrukcje lokalnych podsumowań';

  @override
  String get localSummaryInstructionsHint =>
      'Na przykład: skup się na decyzjach, zadaniach i terminach.';

  @override
  String get localSummaryInstructionsPrivacy =>
      'Te instrukcje pozostają na tym urządzeniu i nigdy nie są wysyłane do Gemini ani ChatGPT.';

  @override
  String get localSummarySaveFailed =>
      'Nie udało się zapisać instrukcji lokalnego podsumowania.';

  @override
  String get localSummaryInstructionsTitle => 'Twoje instrukcje podsumowań';

  @override
  String llmModelDetails(String quantization, String license, int ram) {
    return '$quantization · $license · szacowana minimalna pamięć RAM: $ram GB';
  }

  @override
  String llmModelNeedsRam(String size, int ram) {
    return 'pobieranie $size · szacowana minimalna pamięć RAM: $ram GB';
  }

  @override
  String get notificationCenterTitle => 'Powiadomienia';

  @override
  String get notificationsEmpty => 'Brak powiadomień';

  @override
  String get activityInProgress => 'W toku';

  @override
  String get activityCompleted => 'Ukończono';

  @override
  String get activityPaused => 'Wstrzymano';

  @override
  String get activityFailed => 'Niepowodzenie';

  @override
  String get progressUploadGemini => 'Przesyłanie audio do Gemini';

  @override
  String get progressProcessingGemini => 'Przetwarzanie przez Gemini';

  @override
  String cassetteReadyCount(int ready, int total) {
    return '$ready/$total gotowe';
  }
}
