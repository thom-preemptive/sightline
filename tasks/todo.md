# Sightline — Implementation Plan

Decisions referenced as Dn are in `docs/DECISIONS.md`.

## M0 — Project skeleton ✅ (2026-12-02)
- [x] Folder, git, XcodeGen `project.yml`, Info.plist privacy strings, hardened-runtime entitlements
- [x] `PrompterPanel`: borderless, `.statusBar` level, all Spaces + full-screen auxiliary, `sharingType = .none`
- [x] ORP placement logic + tests
- [x] README, PRIVACY, CONTRIBUTING, CLA, LICENSE, CI + CLA workflows
- Verified: build + 3 tests pass locally; strip renders at layer 25, 1720×180 top-center, window sharing state 0 (excluded from capture).

## M1 — Prompter window (D2–D4)
- [ ] Resize handles; persist frame per display ID
- [ ] Display picker in menu; default built-in, else main
- [ ] Respect notch safe area; handle display connect/disconnect
- [ ] Capture-exclusion toggle
- [ ] **Verify D3 with ScreenCaptureKit** (Zoom, Meet in Chrome, QuickTime, OBS). `sharingType = .none` is honored by legacy `CGWindowList` capture (confirmed) but SCK-based capture on recent macOS may ignore it. If so, document the limitation and investigate alternatives.
- Verify: manual checklist + screenshots on built-in and external displays.

## M2 — Markdown → prompter model (D11)
- [ ] Parse with `swift-markdown` (Apache-2.0, GPL-compatible) into a token stream: words with style, paragraph breaks, stage directions (HTML comments)
- [ ] Strip links (keep text), images, code blocks
- [ ] Stable word indexes (shared position for Scroll/RSVP, D13)
- Verify: unit tests on fixture documents.

## M3 — Scroll engine (D6, D12)
- [ ] CADisplayLink-driven smooth scroll at WPM; reading line at 1/3
- [ ] Font size, line width, mirror, presets
- Verify: frame-time logging, no drops at 120 Hz on long docs.

## M4 — Documents & editor (D7–D9, D19, D20)
- [ ] Session list (reorder, jump), security-scoped bookmarks
- [ ] Editor window with Markdown highlighting + live preview; live push to prompter preserving position
- [ ] Create / save / remove-from-list / move-to-Trash (confirm)
- [ ] File watching; auto-reload when clean, keep-mine/take-theirs when dirty
- [ ] Session restore; Shift at launch = fresh
- Verify: unit tests for document store; manual external-edit scenario with VS Code.

## M5 — RSVP mode (D13–D18)
- [ ] Chunker (phrase ≤3 words, never across punctuation; single-word option)
- [ ] Dwell timing with multipliers; blank beats at paragraphs/stage directions
- [ ] ORP-pinned renderer with guide ticks; optional look-ahead
- [ ] Mode switch preserving word index
- Verify: unit tests for chunker and timing.

## M6 — Voice pacing (D5, D6, D17)
- [ ] Mic permission flow
- [ ] `SpeechAnalyzer` on-device transcription → fuzzy alignment to script word index
- [ ] Lost-sync detection → VAD gate fallback → re-acquire
- [ ] Speed ceiling rule; RSVP hold-until-caught-up
- Verify: alignment unit tests on recorded transcripts with ad-libs/skips; manual read-through.

## M7 — Controls (D10)
- [ ] Rebindable global hotkeys; pedal keys (PageUp/Down, arrows)

## M8 — Telemetry (D30–D32)
- [ ] `Telemetry` protocol, no-op default, compile flag to remove
- [ ] Aptabase backend; MetricKit forwarding; opt-in first-run sheet; sent-events log; resettable install ID
- Verify: zero network calls before consent (proxy check).

## M9 — Release pipeline (D21, D23, D24)
- [ ] Set DEVELOPMENT_TEAM once Team ID is provided; Developer ID signing
- [ ] `scripts/release.sh`: archive → notarize (`notarytool`) → staple → dmg
- [ ] Sparkle (EdDSA keys, appcast on GitHub Pages/Releases)
- [ ] GitHub Actions release workflow on tags (secrets: cert, notary API key)
- [ ] Homebrew cask

## M10 — README showcase (D35)
- [ ] Animated SVG of Scroll → RSVP morph rendered from the app's own renderer
- [ ] "Eyes stay on the lens" diagram
- [ ] Screenshots

## Pending inputs
- Apple Developer Team ID (Thom)
