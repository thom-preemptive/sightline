# Contributing to Sightline

Thanks for helping. A few things to know before you open a PR.

## Setup

1. macOS 26+, Xcode 26+.
2. `brew install xcodegen`
3. `xcodegen generate` (the `.xcodeproj` is generated from `project.yml` and not committed)
4. `xcodebuild -project Sightline.xcodeproj -scheme Sightline -destination 'platform=macOS' test`

## Ground rules

- **Privacy first.** No code may send audio, transcripts, script text, or file names/paths off the device. Any new telemetry event must be added to the table in `PRIVACY.md` in the same PR.
- **Tests.** Pure logic (ORP placement, timing, Markdown parsing, speech alignment) gets Swift Testing unit tests.
- **Small PRs** with a clear description of what changed and why.
- **License headers.** New Swift files start with `// SPDX-License-Identifier: GPL-3.0-or-later`.

## Contributor License Agreement

On your first PR the CLA bot will ask you to sign the [CLA](CLA.md) by posting a comment. You keep copyright in your contribution; the CLA grants the project the right to distribute it under GPL-3.0 and under other licenses in the future (for example, for an App Store build).

## Reporting bugs

Include your macOS version, Mac model, Sightline version, and steps to reproduce. Please don't attach scripts or recordings you don't want public.
