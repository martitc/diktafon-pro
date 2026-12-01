<h1 align="center"> 
  <img src="media/icon.png" height="40" align="top" alt=""> Diktafon Pro
</h1>

<p align="center">
  An independent fork of <a href="https://github.com/jaromiru/diktafon">jaromiru/diktafon</a>, maintained at <a href="https://github.com/martitc/diktafon-pro">martitc/diktafon-pro</a>.
</p>

> Diktafon Pro is an independent, experimental fork. This release adds local audio import, editable note names, optional Gemini transcription and summaries, ChatGPT OAuth summaries, and additional on-device summary models. It is not an official release of the upstream app.

<p align="center">
 <b>Voice memos on cassette tapes — transcribe and summarize locally or with the cloud provider you choose.</b>
</p>

<p align="center">
  <img src="media/01-home.png" width="15%" alt="Home shelf with cassettes">
  <img src="media/03-cassette.png" width="15%" alt="Cassette tape with transcript and summary">
  <img src="media/04-settings.png" width="15%" alt="Settings screen">
</p>

Diktafon is a voice-memo app built around one idea: capturing a thought and
finding it again later must feel effortless. The feel is nostalgic — inspired
by the tape devices of the past, memos live on topic-based **cassettes**, and
each cassette plays as **one continuous tape** of chronologically ordered
recordings.

### Key features

- 📼 **Simple to use** — Controls you already know, inspired by real tape
  recorders: keep each topic on its own cassette — press record, talk, and
  rewind to find it again.
- 🚀 **Modern** — Automatic transcriptions and summaries: every memo
  transcribed, every cassette summarised and titled.
- 🔒 **Choose your privacy level** — Whisper, Qwen, and Gemma can run on
  device. If selected, Gemini receives audio for transcription or transcript
  text for summaries; ChatGPT OAuth receives transcript text for summaries.
  Cloud work never falls back silently to another provider.
- 🌍 **Built for you** — Speaks your language, in recordings, summaries, and
  the app itself.
- ⓪ **Free & open-source** — No cost, no ads, no lock-in; MIT-licensed —
  read the code, build it yourself, make it yours.

<p align="center">
  <img src="media/lang/en.png" width="19%" alt="English"> <img src="media/lang/ar.png" width="19%" alt="Arabic"> <img src="media/lang/cs.png" width="19%" alt="Czech"> <img src="media/lang/de.png" width="19%" alt="German"> <img src="media/lang/es.png" width="19%" alt="Spanish">
</p>
<p align="center">
  <img src="media/lang/fa.png" width="19%" alt="Persian"> <img src="media/lang/fr.png" width="19%" alt="French"> <img src="media/lang/hi.png" width="19%" alt="Hindi"> <img src="media/lang/id.png" width="19%" alt="Indonesian"> <img src="media/lang/it.png" width="19%" alt="Italian">
</p>
<p align="center">
  <img src="media/lang/ja.png" width="19%" alt="Japanese"> <img src="media/lang/ko.png" width="19%" alt="Korean"> <img src="media/lang/pl.png" width="19%" alt="Polish"> <img src="media/lang/pt.png" width="19%" alt="Portuguese"> <img src="media/lang/ru.png" width="19%" alt="Russian">
</p>
<p align="center">
  <img src="media/lang/tr.png" width="19%" alt="Turkish"> <img src="media/lang/uk.png" width="19%" alt="Ukrainian"> <img src="media/lang/vi.png" width="19%" alt="Vietnamese"> <img src="media/lang/zh-Hans.png" width="19%" alt="Chinese (Simplified)"> <img src="media/lang/zh-Hant.png" width="19%" alt="Chinese (Traditional)">
</p>
<p align="center">
  <sub>English · العربية · Čeština · Deutsch · Español · فارسی · Français · हिन्दी · Bahasa Indonesia · Italiano · 日本語 · 한국어 · Polski · Português · Русский · Türkçe · Українська · Tiếng Việt · 简体中文 · 繁體中文</sub>
</p>

### More features

- **One-tap capture** — open a cassette, press record. No naming, no setup,
  no network required.
- **Tap-to-seek transcripts** — tap any word in a transcript and the tape
  jumps right there.
- **Speaker turns on Android** — choose **Separate speakers** in Settings
  for new recordings, or use the memo menu on a saved transcript. The first
  use downloads about 35 MB of models. Tap a speaker name to edit it or the
  timestamp to hear the turn. Clear first-person introductions in Spanish
  and Catalan can name the speaker.
- **Summaries that keep up** — a gist of each longer memo, key points from
  full-length recordings, cassette summaries, and suggested titles.
- **Noise-aware transcription** — voice-activity detection keeps background
  noise and silence from turning into invented sentences (no phantom words
  on a windy pause), and the default model adds a rumble filter that helps
  outdoor recordings. The original audio is never altered.
- **The tape illusion** — gapless playback with a colour-coded segment bar;
  memo boundaries are marked by a soft chime (optional). Scrub, seek, and
  skip across the whole tape as if it were one recording.
- **Any language, any tape** — the spoken language is auto-detected per memo,
  so one cassette may freely mix languages.
- **Export & import** — any cassette (or all of them) exports as a single
  archive with the audio and readable text inside; importing is additive —
  nothing gets overwritten.
- **Little things** — light & dark themes, cassette colour labels,
  retranscribe-cassette, per-memo copy and delete.
- **Choose a summarizer** — use local Qwen or Gemma models, Gemini with your
  own API key, or a model available through your ChatGPT subscription. Local
  summary instructions stay on device; Gemini summary instructions are sent
  with the transcript to Google.
- **Choose a transcriber** — run Whisper locally or send audio to Gemini with
  your own API key. Models are selected in Settings; local model weights are
  downloaded to the device.
- **Track long jobs** — see honest progress on a note and whether each cassette
  is still working or ready. The notification center records completed work
  and model-download status, with links back to the related note or settings.
- **Downloads that explain themselves** — local model downloads run in the
  background, show their status in the app, and check free storage before a
  fresh attempt after an interrupted download.

## Install

### Android

Download Diktafon Pro from the [Diktafon Pro releases page](https://github.com/martitc/diktafon-pro/releases).
Requires Android 7.0 (API 24) or newer. Local model availability depends on
device memory and storage. F-Droid and Google Play links in the upstream
project belong to the original Diktafon app, not this fork.

To sideload, download `diktafon-<version>-android-arm64-v8a.apk`
(64-bit phones; the `x86_64` APK is for emulators) from the
[Diktafon Pro releases page](https://github.com/martitc/diktafon-pro/releases) and install
it — you may need to allow "install unknown apps" for your browser or file
manager.

These releases provide APKs for direct installation. Google Play distribution
will be configured separately after the Play Console credentials and signing
key are ready; it requires a signed Android App Bundle (AAB).

Alternatively, install from a computer with
[adb](https://developer.android.com/tools/adb) (USB debugging enabled on the
device):

```bash
adb install diktafon-<version>-android-arm64-v8a.apk
```

### iOS and desktop plans

This fork's release pipeline does not build or distribute an iOS app. The
current supported mobile release is Android. A future Mac and Windows desktop
companion is planned, with Google Drive sync for cassettes, recordings,
transcripts, summaries, and settings, plus access to stronger desktop models.
That cross-device sync and desktop app are not available yet.

### Linux

Download `diktafon-<version>-linux-x64.tar.gz` from the
[Diktafon Pro releases page](https://github.com/martitc/diktafon-pro/releases), then:

```bash
tar xzf diktafon-<version>-linux-x64.tar.gz
# Runtime dependencies: playback (libmpv), recording (parecord + ffmpeg)
sudo apt install libmpv2 pulseaudio-utils ffmpeg
./diktafon-<version>-linux-x64/diktafon
```

Built on Ubuntu 24.04 (glibc 2.39); older distributions should build from
source instead.

### Verifying a download

Each release ships a `SHA256SUMS` file. Releases built by the repository's CI workflow may also include a GitHub
[build-provenance attestation](https://docs.github.com/en/actions/security-for-github-actions/using-artifact-attestations). Check the release notes to see whether an attestation is available:

```bash
sha256sum -c SHA256SUMS --ignore-missing
gh attestation verify diktafon-<version>-android-arm64-v8a.apk --repo martitc/diktafon-pro  # only when the release provides an attestation
```

## Building from source

Prerequisites:

- **Flutter 3.47.8** — the version used by the release workflow.
- **Linux target:** clang, cmake, ninja-build, pkg-config, libgtk-3-dev
  (plus the runtime packages above).
- **Android target:** Android SDK with NDK 28.2.13676358 and Java 17.
  whisper.cpp and llama.cpp are vendored under `native/` and built
  automatically by the Flutter build (CMake / `externalNativeBuild`).

```bash
git clone https://github.com/martitc/diktafon-pro.git
cd diktafon-pro
flutter pub get

flutter run -d linux                     # desktop dev run
flutter build linux --release            # → build/linux/x64/release/bundle/
flutter build apk --release --split-per-abi \
  --target-platform android-arm64,android-x64  # → build/app/outputs/flutter-apk/

# Install on a connected Android device (-r replaces an existing install):
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Release APKs are signed with the debug key unless you provide
`android/key.properties` (see the [Flutter signing docs](https://docs.flutter.dev/deployment/android#sign-the-app);
the file and keystores are gitignored).

### Tests

```bash
flutter analyze && flutter test          # static analysis + unit/widget tests
flutter test integration_test -d linux   # end-to-end flows on the desktop build
```

The integration tests cover record → play → transcribe → summarize flows.
The transcription and summarization steps run the real engines only when
pointed at locally downloaded models, and skip cleanly otherwise:

```bash
export DIKTAFON_WHISPER_MODEL=/path/to/ggml-tiny-q5_1.bin  # huggingface.co/ggerganov/whisper.cpp
export DIKTAFON_LLM_MODEL=/path/to/Qwen3-0.6B-Q8_0.gguf    # huggingface.co/Qwen/Qwen3-0.6B-GGUF
flutter test integration_test -d linux
```

## Acknowledgments & License

Designed by Jaromír Janisch, implemented by
[Claude Code](https://claude.com/claude-code).

Licensed under MIT — see [`LICENCE.md`](LICENCE.md) for details, including
the licences of the vendored engines, bundled fonts, the bundled Silero VAD
model, and the runtime-downloaded models. The software is provided "as is",
without warranty of any kind.
