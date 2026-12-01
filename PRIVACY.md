# Diktafon Pro — Privacy Policy

Diktafon Pro is a voice-memo app based on Jaromír Janisch's Diktafon.
Recordings and text are stored on your device. You can use local models
for transcription and summaries. Cloud processing is optional and is
selected in Settings.

## Data stored on your device

The app's private storage holds your recordings, transcripts, summaries,
cassette labels and settings. The app uses the platform's secure storage
for the Gemini API key and ChatGPT sign-in tokens.
Speaker labels and names are saved with the transcript of each recording.
Voice separation runs on the device. It uses voice features temporarily
while processing and stores only the resulting turns and labels.

## Network use

- **Local models:** At your request, the app downloads the model files over
  HTTPS from Hugging Face, GitHub and their content delivery networks.
  The download services receive standard connection information such as
  your IP address.
  [Hugging Face privacy policy](https://huggingface.co/privacy), [GitHub privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement)
- **Gemini:** If you choose it for transcription, the app sends the audio
  to Google. If you choose it for summaries, the app sends transcript
  text and the Gemini instructions you set. Your API key authenticates
  requests to Google.
  [Gemini API terms and data use](https://ai.google.dev/gemini-api/terms)
- **ChatGPT:** If you connect your account and choose it for summaries,
  the app authenticates with OpenAI and sends transcript text to produce
  summaries and suggested titles.
  [OpenAI privacy policy](https://openai.com/policies/privacy-policy/)

Diktafon Pro has no analytics, crash-reporting service or advertising. The
project's maintainers do not receive your recordings, transcripts or credentials.

## Android permissions and backups

- **Microphone:** Records audio when you start a recording.
- **Internet:** Downloads models and connects to the cloud provider you select.
- **Notifications:** Shows progress and completion for recordings, model downloads
  and processing, according to your Android permissions and app settings.
- **Android backup:** Your system backup can include the database with
  cassette labels, transcripts and summaries. Cloud device backups exclude
  recordings and models. Supported device-to-device transfers may include
  recordings. Cloud credentials are excluded from both backup paths.
- **Exports:** You select where to save a ZIP archive. If you select a cloud
  storage provider in Android's file picker, it handles the archive according
  to its own terms.

## Data retention and deletion

Removing a memo or cassette deletes its recordings and derived text from the
app's library. Backups and exported copies are managed separately. If you
use a cloud provider, deleting a local memo does not delete data previously
sent to that provider. Review its terms for retention and deletion options.

Diktafon Pro is not directed at children. Questions about the app can be
sent through the [Diktafon Pro repository](https://github.com/martitc/diktafon-pro).
