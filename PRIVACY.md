# Privacy

Sightline is a teleprompter that listens to your microphone and displays your private scripts. It is built so that neither leaves your Mac, iPhone or iPad.

## What never leaves your device

- Microphone audio
- Speech recognition results (transcripts)
- Script contents, file names, and file paths (one exception you control: the AI script assist below)

Speech recognition uses Apple's on-device `SpeechAnalyzer`. Sightline does not use server-based recognition.

## Telemetry (opt-in, off by default)

On first launch Sightline asks whether you want to share anonymous usage data. The default is **no**. You can change your answer any time in Settings → Privacy.

If you opt in, Sightline sends:

| Category | Examples |
|---|---|
| Environment | App version, macOS version, Mac model class |

The iOS app sends no telemetry yet.
| Usage | Which mode (Scroll/RSVP/PRISM) and features are used, session length; when the AI assist is used, the provider type (Apple, Anthropic, OpenAI-compatible), whether it was a selection or the whole script, and whether you accepted or rejected the result |
| Performance | Speech-follow tracking quality (how often it loses its place, recognition latency, fallbacks to voice-activity mode), launch time, scroll frame drops |
| Stability | Crash and hang diagnostics from Apple MetricKit |

Events carry a random installation ID that you can reset in Settings. It is not linked to your Apple ID, name, email, or any other identity.

Every event sent is listed in Settings → Privacy → Sent Events.

## AI script assist (optional)

The editor's AI panel can rewrite a selection or the whole script. You choose the model in Settings → AI:

- **Apple Intelligence** (default) runs on your device. Nothing is sent anywhere.
- **Local servers** (Ollama, LM Studio, or any endpoint on `localhost`) stay on your machine.
- **Cloud providers** (Anthropic, OpenAI, OpenRouter or another OpenAI-compatible endpoint) receive the text you asked to improve and your instruction, **only when you press an AI button**, under your own API key and that provider's privacy terms. Sightline shows a one-time notice per provider before the first request.

API keys are stored in your device's Keychain, never in Sightline's settings file. Telemetry never includes prompts, script text or AI responses.

## Where telemetry goes

Events are sent to [Aptabase](https://aptabase.com), an open-source, privacy-focused analytics service (server licensed AGPL-3.0, self-hostable). The integration sits behind a `Telemetry` protocol in the source, so builds from forks can send to their own Aptabase instance or remove telemetry at compile time.

## Questions

Open an issue on GitHub.
