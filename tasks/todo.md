# Sightline — Implementation Plan

Decisions referenced as Dn are in `docs/DECISIONS.md`.

## M0 — Project skeleton ✅ (2026-12-02)
- [x] Folder, git, XcodeGen `project.yml`, Info.plist privacy strings, hardened-runtime entitlements
- [x] `PrompterPanel`: borderless, `.statusBar` level, all Spaces + full-screen auxiliary, `sharingType = .none`
- [x] ORP placement logic + tests
- [x] README, PRIVACY, CONTRIBUTING, CLA, LICENSE, CI + CLA workflows
- Verified: build + 3 tests pass locally; strip renders at layer 25, 1720×180 top-center, window sharing state 0 (excluded from capture).

## M1 — Prompter window (D2–D4) ✅ (2026-12-02)
- [x] Resizable borderless panel (edge handles while paused); frame persisted per display ID
- [x] Display picker (Settings › Prompter); default built-in, else main; re-place on display changes
- [x] Notch safe area respected in default dock
- [x] Capture-exclusion toggle
- [x] **D3 verified with ScreenCaptureKit** on macOS 27.2: `SCScreenshotManager` display capture omits the strip when excluded and shows it when the toggle is off.
- [ ] Manual spot-check in Zoom / Meet / OBS screen share (expected to match SCK result)
- [ ] Test on a MacBook built-in display with notch (dev machine is an external-display Mac)

## M2 — Markdown → prompter model (D11) ✅
- [x] Own line-based parser (no dependency): headings, paragraphs, lists, blockquotes, emphasis, stage directions (HTML comments, inline or multi-line)
- [x] Strip links (keep text), images, code blocks; source line per word for editor jump
- [x] Stable word indexes (shared position for Scroll/RSVP, D13)
- Verified: ScriptTests.

## M3 — Scroll engine (D6, D12) ✅
- [x] 120 Hz timer-driven scroll at WPM; reading line (default 1/3); dims read words
- [x] Font size, line width, reading line, mirror, presets
- [x] Frame-drop counter (telemetry)
- Verified: screenshots of live scroll. Profiled a 5,000-word script: SwiftUI `.offset` at 120 Hz cost ~68% CPU (Debug); moving a hosted layer with a transform brought it to ~12% (short script 35% → 6%).

## M4 — Documents & editor (D7–D9, D19, D20) ✅
- [x] Session list (reorder, select), security-scoped bookmarks with plain fallback
- [x] Editor + reading preview (click paragraph to seek); live reparse preserving position
- [x] Create / save / remove-from-session / move-to-Trash (confirmed); save prompt on quit
- [x] File watching incl. atomic saves; auto-reload when clean, keep-mine/take-theirs banner when dirty
- [x] Session restore; Shift at launch = fresh
- [x] Double-click strip (paused) → select that line in the editor
- Verified: atomic external save reloaded live during playback (113 → 120 words, position kept).
- [x] Markdown syntax highlighting in the editor (NSTextView wrapper; jump-to-line selects and flashes the line)
- [x] Unit tests for DocumentStore (temp dir): save, external reload, conflict, own-save, remove, session round-trip

## M5 — RSVP mode (D13–D18) ✅
- [x] Chunker (≤N words, never across punctuation); phrase ORP snapped to a letter
- [x] Dwell multipliers; beats at paragraphs; stage directions shown dimmed during beats
- [x] ORP-pinned renderer with guide ticks; optional look-ahead
- [x] Mode switch preserving word index
- Verified: RSVPChunkerTests; screenshots.

## M6 — Voice pacing (D5, D6, D17) ✅ (pending live mic test)
- [x] Mic permission flow; on-device model download via AssetInventory
- [x] `SpeechAnalyzer` + `SpeechTranscriber` (volatile results) → `ScriptAligner` (tail match, slack for ad-libs/skips, OSA edit distance)
- [x] Lost-sync → voice-activity gate fallback (adaptive noise floor) → re-acquire; resync jump when speaker skips ahead >20 words
- [x] Speed ceiling rule; RSVP hold-until-caught-up (Pacer)
- Verified: ScriptAlignerTests, PacerTests; `scripts/speech-check.sh` runs synthesized speech through the real on-device analyzer and tracks word by word.
- [ ] Live read-through with a real microphone (needs Thom: mic permission prompt)
- [x] Recognition latency (audio time → result time) reported as mean ms in session_ended

## M7 — Controls (D10) ✅
- [x] Carbon global hotkeys (no Accessibility permission), rebindable in Settings
- [x] Pedal keys while frontmost (not in text fields); optional global PageUp/PageDown
- [ ] Test with a physical Bluetooth clicker

## M8 — Telemetry (D30–D32) ✅
- [x] `TelemetryBackend` protocol, no-op default, `SIGHTLINE_NO_TELEMETRY` compile flag
- [x] Aptabase backend (key from build setting `SIGHTLINE_APTABASE_APP_KEY`); MetricKit crash/hang counts; opt-in sheet; sent-events log; resettable install ID
- [x] Events: app_launched, session_started/ended (tracking share, sync losses, resync jumps, frame-drop share), mode_switched, diagnostics
- [x] Create Aptabase app, add key as CI secret / local xcconfig (US region; events confirmed arriving)
- [ ] Proxy check: zero requests before consent

## M9 — Release pipeline (D21, D23, D24)
- [x] Set DEVELOPMENT_TEAM (D438B49WZ6)
- [x] Developer ID Application certificate created (login keychain, valid)
- [x] Signing secrets in GitHub (scripts/setup-signing-secrets.sh)
- [x] `scripts/release.sh`: archive → notarize (`notarytool`) → staple → dmg (untested until signing identity exists)
- [x] Sparkle 2.10 integrated; updater inactive until `SIGHTLINE_SPARKLE_PUBLIC_KEY` set
- [x] Sparkle EdDSA keys generated (private key in login keychain); public key in project.yml (Release)
- [x] Appcast feed on gh-pages; release workflow signs + appends entries (scripts/appcast.sh)
- [x] Sparkle private key in CI (scripts/setup-sparkle-secret.sh)
- [x] `.github/workflows/release.yml` on `v*` tags: signed+notarized dmg with secrets, unsigned zip prerelease without
- [x] Homebrew cask template `packaging/sightline.rb`
- Verified: Release config builds; ad-hoc signature has hardened runtime + audio-input entitlement.

## M10 — README showcase (D35)
- [x] Animated SVG of Scroll → RSVP (`assets/modes.svg`, phrases/ORP from the app's chunking rules)
- [x] "Eyes stay on the lens" diagram (`assets/gaze.svg`)
- [x] Strip screenshots (Scroll, RSVP)
- [ ] Control-window screenshot (blocked by a system permission dialog during capture)

## Pending inputs

## M11 — Placement cycle, PRISM, AI assist (D64–D70)
- [x] ⌃⌥P cycles Docked → Top edge → Hidden; placement persisted; per-placement frames; notch band
- [x] `DisplayMode.prism`; engine treats RSVP/PRISM as serial modes; PRISM uses 1-word chunks
- [x] `PrismWindow` (prev/current/next per paragraph rules) + unit tests
- [x] PRISM view: fixed ORP center, gray neighbours, 80 ms slide
- [x] Mode drop-down; ⌃⌥M cycles three modes; remove RSVP corner look-ahead
- [x] AI providers: Apple Foundation Models, Anthropic, OpenAI-compatible; keys in Keychain
- [x] Prompt template library (10 built-ins, edit/duplicate/delete/add/reset) + tests
- [x] Settings → AI tab; one-time cloud notice; PRIVACY.md
- [x] Editor AI side panel: template, instruction, Improve Selection / Whole Script, before/after, Accept (undoable) / Reject
- [x] Verify: build, 64 tests, offscreen renders of the AI panel and Settings → AI
- [ ] Live check (needs the user's running instance closed): PRISM slide, ⌃⌥P cycle, a real AI rewrite + ⌘Z

## M12 — iOS app (D71)
- [x] Step 1: extract `SightlineCore` local package (model, engine, settings, voice, AI, telemetry); Mac app unchanged; 65 tests pass; core builds for iOS Simulator; CI builds core for iOS
- [x] Step 2: shared SwiftUI prompter views in core (script column, block view, RSVP, PRISM, ORP word, reading-line marker, progress hairline); PRISM measures with Core Text (matches NSFont within 0.5 pt, tested)
- [x] Document storage protocol: not needed; iOS uses `DocumentGroup` (D72)
- [x] iOS scroll host `ScrollStripIOS`; scroll geometry shared in core
- [x] Step 3: `SightlineMobile` iOS target: document list (Files/iCloud), editor, full-screen prompter with mirror, voice pacing (AVAudioSession), Bluetooth remote keys
- [ ] Verify live in the simulator and on a device (simulator access not yet granted)
- [x] iOS AI assist (sheet; runner + settings form shared in core)
- [x] iOS Settings sheet (text, presets, voice, RSVP, AI); sections shared with Mac
- [ ] iOS follow-ups: telemetry consent, app icon (after #7)
- [x] Step 4: iOS CI: core tests on iOS Simulator + app build
- [ ] Step 5: App Store provisioning, TestFlight
