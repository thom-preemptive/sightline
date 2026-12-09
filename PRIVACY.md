# Privacy

Sightline is a teleprompter that listens to your microphone and displays your private scripts. It is built so that neither leaves your Mac.

## What never leaves your device

- Microphone audio
- Speech recognition results (transcripts)
- Script contents, file names, and file paths

Speech recognition uses Apple's on-device `SpeechAnalyzer`. Sightline does not use server-based recognition.

## Telemetry (opt-in, off by default)

On first launch Sightline asks whether you want to share anonymous usage data. The default is **no**. You can change your answer any time in Settings → Privacy.

If you opt in, Sightline sends:

| Category | Examples |
|---|---|
| Environment | App version, macOS version, Mac model class |
| Usage | Which mode (Scroll/RSVP) and features are used, session length |
| Performance | Speech-follow tracking quality (how often it loses its place, recognition latency, fallbacks to voice-activity mode), launch time, scroll frame drops |
| Stability | Crash and hang diagnostics from Apple MetricKit |

Events carry a random installation ID that you can reset in Settings. It is not linked to your Apple ID, name, email, or any other identity.

Every event sent is listed in Settings → Privacy → Sent Events.

## Where telemetry goes

Events are sent to [Aptabase](https://aptabase.com) (hosted in the United States), an open-source, privacy-focused analytics service (server licensed AGPL-3.0, self-hostable). The integration sits behind a `Telemetry` protocol in the source, so builds from forks can send to their own Aptabase instance or remove telemetry at compile time.

## Questions

Open an issue on GitHub.
