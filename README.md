<p align="center">
  <img src="assets/hero.svg" alt="Sightline: one word at a time, right under your camera" width="100%">
</p>

<h1 align="center">Sightline</h1>

<p align="center">
  <b>The teleprompter that lives under your webcam and listens to you read.</b><br>
  Native macOS · on-device speech · open source (GPL-3.0)
</p>

<p align="center">
  <a href="https://github.com/thom-preemptive/sightline/actions/workflows/ci.yml"><img src="https://github.com/thom-preemptive/sightline/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/macOS-26%2B-black?logo=apple" alt="macOS 26+">
  <img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="GPL-3.0">
  <img src="https://img.shields.io/badge/audio-never%20leaves%20your%20Mac-3ddc97" alt="Audio never leaves your Mac">
</p>

---

> **Status: alpha.** Scroll and RSVP modes, the live editor, speech-follow and hotkeys all work from source. Signed downloads come with the first public release. Watch the repo to follow along.

## The problem

Every teleprompter app makes the same trade: read your notes, or look at your audience. Your eyes drift down to the script, and the person on the other end of the call watches you look away.

## The fix

Sightline pins a thin, black reading strip **directly beneath your camera** and keeps the words you are reading as close to the lens as the glass allows.

<p align="center"><img src="assets/gaze.svg" alt="Gaze angle: about 15 degrees below the lens with a script window, about 2 degrees with Sightline" width="90%"></p>

## Two ways to read

<p align="center"><img src="assets/modes.svg" alt="Animated: scroll mode gliding past the reading line, then RSVP flashing phrases pinned on a red letter" width="100%"></p>

| **Scroll** | **RSVP** |
|---|---|
| Classic prompter. Text glides up past a reading line one-third of the way down the strip. | Rapid Serial Visual Presentation. One word or short phrase at a time, pinned in place, with the **Optimal Recognition Point** letter in red so your eyes never travel at all. |
| Best for: long-form delivery, natural phrasing. | Best for: short takes, rehearsal, absolute eye contact. |

<p align="center">
  <img src="assets/screenshots/scroll.png" alt="Scroll mode: words already read are dimmed above the reading line" width="100%"><br>
  <sub><b>Scroll.</b> Words you've read dim; the red markers show the reading line.</sub>
</p>
<p align="center">
  <img src="assets/screenshots/rsvp.png" alt="RSVP mode: one phrase pinned on its red recognition letter, the next phrase previewed" width="100%"><br>
  <sub><b>RSVP.</b> The red letter never moves; an optional preview shows what's next.</sub>
</p>

Switch modes mid-take. Your place carries over.

## It keeps pace with *you*

Sightline listens through your microphone and follows along word by word using Apple's **on-device** speech recognition.

- **Slow down to make a point?** The script waits.
- **Stop to breathe?** It holds.
- **Ad-lib a sentence?** It finds you again when you're back on the page.
- **Your speed setting is the ceiling.** Your voice can slow the scroll or pause it, but never push it faster than you asked for.

Prefer to drive? Turn the mic off and use a fixed speed, hotkeys, or a Bluetooth page-turner pedal.

## Features

- 📝 **Markdown scripts.** Open any number of `.md` files from anywhere on disk; they stay where they live.
- ✏️ **Edit live.** Fix a line in the editor window and the prompter updates in place without losing your spot. Create, save, and delete (to the Trash, always confirmed).
- 🔄 **Plays well with others.** Edit the same file in Obsidian or VS Code and Sightline picks up the change.
- 🎬 **Stage directions.** `<!-- smile, slow down -->` shows as dimmed cues you won't read aloud.
- 🙈 **Invisible on screen share.** The strip is excluded from screen capture by default.
- 🔠 **Your read, your way.** Type size, line width, reading-line position, mirror mode for beam-splitter glass, and saved presets.
- ⌨️ **Hands-free.** Rebindable global hotkeys; PageUp/PageDown/arrow pedals work out of the box.

## Install

> Signed builds arrive with the first public release.

```bash
brew install --cask sightline
```

### Build from source

Requires macOS 26+, Xcode 26+, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
git clone https://github.com/thom-preemptive/sightline.git
cd sightline
brew install xcodegen
xcodegen generate
open Sightline.xcodeproj
```

Run the tests, and check speech-follow end to end without a microphone (synthesized speech through Apple's on-device recognizer):

```bash
xcodebuild -project Sightline.xcodeproj -scheme Sightline -destination 'platform=macOS' test
scripts/speech-check.sh
```

New to it? Open [`examples/welcome.md`](examples/welcome.md) and press ⌘↩.

## Keyboard

| Action | Global hotkey | Menu |
|---|---|---|
| Play / Pause | ⌃⌥Space | ⌘↩ |
| Faster / Slower | ⌃⌥↑ / ⌃⌥↓ | ⌘] / ⌘[ |
| Bigger / Smaller text | ⌃⌥= / ⌃⌥- | ⌘+ / ⌘- |
| Scroll ↔ RSVP | ⌃⌥M | ⌘1 / ⌘2 |
| Next / Previous paragraph | ⌃⌥→ / ⌃⌥← | PageDown / PageUp, arrows, clicker |
| Show / Hide prompter | ⌃⌥P | ⇧⌘P |

Global hotkeys are rebindable in Settings › Hotkeys and work in any app, no Accessibility permission required. Double-click the strip while paused to jump to that line in the editor.

## Privacy, in plain words

- 🎙️ **Your voice never leaves your Mac.** Speech recognition runs on-device. No audio, transcript, or script text is ever uploaded.
- 📊 **Telemetry is opt-in and off by default.** If you turn it on, Sightline sends anonymous product signals (version, which features you use, how well speech-follow kept its place, crashes) so we can make it better. Never your words, your files, or their names.
- 🔍 **See for yourself.** Settings → Privacy shows every event that has been sent. One switch turns it all off.
- 🧩 **Open all the way down.** Telemetry uses [Aptabase](https://github.com/aptabase/aptabase) (open-source, self-hostable) and Apple's MetricKit behind a small `Telemetry` protocol, so forks can point it at their own server or compile it out entirely.

Full details: [PRIVACY.md](PRIVACY.md).

## Contributing

Issues and pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md). First-time contributors are asked to sign a short [Contributor License Agreement](CLA.md) through a bot on your PR.

## License

[GPL-3.0-or-later](LICENSE). Free to use, study, share, and modify; derivatives stay open.

<p align="center"><sub>teleprompter · eye contact · webcam · speed reading · RSVP · macOS · SwiftUI</sub></p>
