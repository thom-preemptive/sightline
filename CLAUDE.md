# Sightline

Native macOS (26+) and iOS (26+) teleprompter docked under the webcam, with Scroll and RSVP modes and on-device voice pacing. Public repo `thom-preemptive/sightline`, GPL-3.0 with CLA.

`docs/DECISIONS.md` is the authoritative record of product decisions (D1–D35). Read it before changing behavior; record new decisions there with a version/date bump.

## Build & test

```bash
xcodegen generate   # after adding/removing files or editing project.yml
xcodebuild -project Sightline.xcodeproj -scheme Sightline -destination 'platform=macOS' -derivedDataPath build test
```

The `.xcodeproj` is generated and gitignored; `project.yml` is the source of truth. The scheme's tests include the core package's tests.

## Layout (D71)

- `Packages/SightlineCore/`: platform-neutral core shared with the planned iOS app. No AppKit/UIKit imports; anything the app uses must be `public`. Test it alone with `cd Packages/SightlineCore && swift test`.
- `Sightline/`: the macOS app (AppKit editor, prompter panel, hotkeys, Sparkle).
- `SightlineMobile/`: the iOS/iPadOS app (D72). Build: `xcodebuild -project Sightline.xcodeproj -scheme SightlineMobile -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath build-ios CODE_SIGNING_ALLOWED=NO build`.

## Rules

- Privacy is a product feature: never send audio, transcripts, script text, or file names/paths off device. The one exception is the user-initiated AI assist to the cloud provider they configured (D68). New telemetry events must be listed in `PRIVACY.md`.
- Telemetry is opt-in, behind the `Telemetry` protocol; nothing is sent before consent.
- Speech recognition is on-device only (`SpeechAnalyzer`).
- Keep code sandbox-friendly (security-scoped bookmarks for file access) even though v1 ships unsandboxed.
- Team ID `D438B49WZ6` is in `project.yml`; dev builds are ad-hoc signed, releases use Developer ID (D24).
- Every Swift file starts with `// SPDX-License-Identifier: GPL-3.0-or-later`.
- Pure logic gets Swift Testing unit tests.
- Plan in `tasks/todo.md`; record corrections in `tasks/lessons.md`.
