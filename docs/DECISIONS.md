# Teleprompter — Design Decisions

Version 0.23 · 2026-12-09

## Requirements (from kickoff)

- Teleprompter viewport docked just below the top edge of the monitor, directly under the webcam, to keep eye contact while reading.
- Load any number of Markdown documents from disk via a menu.
- Edit the loaded document on the fly without reloading (create, update, delete).
- Listen to the microphone and adapt scroll to the speaker's pace (slow down when the speaker slows).
- Scroll speed adjustable independently of voice pacing.
- Adjustable type size in the prompter window.

## Decisions

### Round 1 (2026-12-02)

| # | Topic | Decision |
|---|-------|----------|
| D1 | Platform | Native macOS only, Swift + SwiftUI. |
| D2 | Prompter window | Borderless, always-on-top strip near top of screen (above menu bar/notch, over full-screen apps incl. Zoom/Meet). Adjustable width/height, centered under camera, position persisted. |
| D3 | Screen share | Excluded from screen capture by default; toggle to allow. |
| D4 | Display | User-selectable display, remembered by display ID; defaults to built-in display. |
| D5 | Voice pacing | Primary: on-device speech-follow (Apple Speech, on-device only — audio never leaves the Mac). Falls back to voice-activity gate when tracking is lost. Manual mode: mic off, fixed speed. |
| D6 | Speed vs voice | Manual speed is the ceiling; voice can only slow or pause. |
| D7 | Documents | Session list of multiple open .md files (reorderable, jump between); files stay where they are on disk. |
| D8 | CRUD | Create new .md; update = edit + save back to original file; delete = confirm, with separate "remove from list" and "move to Trash". |
| D9 | Editing | Separate control/editor window, Markdown editor + preview; edits flow live to prompter preserving scroll position; pause + double-click a line in the strip jumps to it in the editor. |
| D10 | Controls | Rebindable global hotkeys, plus PageUp/PageDown/arrow keys for Bluetooth pedals/clickers. |
| D11 | Markdown rendering | Headings/bold/italic/lists styled for reading; links, images, code blocks stripped; HTML comments shown as dimmed stage directions. |
| D12 | Look | Light text on dark, reading-line marker ~1/3 down, adjustable font size and line width, optional mirror (off by default), saved presets. |

### Added requirement (Round 1 follow-up)

- A selectable **RSVP** display mode (Rapid Serial Visual Presentation, one word at a time at a fixed point with the Optimal Recognition Point letter highlighted) as an alternative to scrolling.

### Round 2 (2026-12-02)

| # | Topic | Decision |
|---|-------|----------|
| D13 | RSVP placement | Display mode alongside Scroll in the same strip; shared word-index position, switchable mid-session. |
| D14 | ORP letter | Standard ORP lookup by word length (1→1st, 2–5→2nd, 6–9→3rd, 10–13→4th, 14+→5th), pinned at a fixed point with guide ticks. |
| D15 | Chunk size | Setting; default phrase mode (≤3 words, never across punctuation); single-word available. |
| D16 | Timing | Base WPM, with dwell multipliers for long words, commas (~1.5×), sentence ends (~2×); blank beat at paragraphs/stage directions. Tunable. |
| D17 | Voice in RSVP | Same as D6 (WPM ceiling, voice slows/pauses) plus hold-until-caught-up under speech-follow. |
| D18 | Look-ahead | Optional dimmed preview of next chunk; off by default. |
| D19 | External edits | Watch open files; auto-reload when clean; keep-mine/take-theirs prompt when dirty. |
| D20 | Session restore | Restore documents, active doc, position, mode, preset on relaunch; Shift at launch starts fresh. |
| D21 | Distribution | Personal use first, but built for eventual **public** distribution from day one (signing, notarization, entitlements, privacy strings set up correctly). |
| D22 | Repo | Git with **public GitHub remote**; Xcode project, `CLAUDE.md`, `tasks/todo.md`, `tasks/lessons.md`. |

### Round 3 (2026-12-02)

| # | Topic | Decision |
|---|-------|----------|
| D23 | Channel | Direct download: signed + notarized .dmg on GitHub Releases, Homebrew cask, Sparkle auto-update (EdDSA public key `qLIfwnrI…` in Release builds only; feed at thom-preemptive.github.io/sightline/appcast.xml on `gh-pages`, updated by the release workflow; build number = commit count). Code kept sandbox-friendly (security-scoped bookmarks). |
| D24 | Apple Developer | Use existing preEmptive Apple Developer team (Team ID `D438B49WZ6`). Release builds are Developer ID signed and notarized; dev builds stay ad-hoc signed so contributors build without certificates. |
| D25 | Min macOS | macOS 26+, `SpeechAnalyzer` only. |
| D26 | GitHub owner | Personal account `thom-preemptive`, public repo. |
| D27 | License | GPL-3.0. |
| D28 | Product name | **Sightline**. Bundle ID `tech.preemptive.sightline`. Repo/folder: `teleprompter` (see Round 4 for repo name). |
| D29 | OSS hygiene | README (creative, showcase-quality), CONTRIBUTING, privacy statement, GitHub Actions CI (build + tests on PR), branch protection on `main`. Telemetry: yes, for product performance and improvement, built on open, GPL-compatible components so any downstream developer can use it. Details in Round 4. |

### Round 4 (2026-12-02)

| # | Topic | Decision |
|---|-------|----------|
| D30 | Telemetry consent | Opt-in (default off) via plain-language first-run prompt; Settings toggle; inspectable "what's been sent" log; single kill switch. |
| D31 | Telemetry scope | Anonymous only: app/OS version, modes and features used, session length, speech-follow tracking quality (lost-sync rate, latency, VAD fallbacks), launch time, scroll frame drops, crashes. Never audio, transcripts, script text, file names or paths. Resettable random install ID. |
| D32 | Telemetry stack | Aptabase (MIT Swift SDK, AGPL self-hostable server; start on their cloud) + Apple MetricKit for crash/perf, forwarded only when opted in. Behind a `Telemetry` protocol so forks can repoint or compile it out. |
| D33 | CLA | Lightweight CLA enforced by CLA Assistant bot, preserving the right to relicense/dual-license (e.g. a future App Store build). |
| D34 | Repo name | GitHub repo `thom-preemptive/sightline`; local folder renamed `~/dev/teleprompter` → `~/dev/sightline`. "Teleprompter" kept as README keyword and repo topic. |
| D35 | README | Hero: webcam dot with one word below it, ORP letter in red; tagline along the lines of "Look them in the eye. Read every word."; animated SVG of scroll morphing into RSVP, generated from the app's own renderer; "eyes stay on the lens" diagram; privacy/telemetry promise block; one-line Homebrew install. |

### Implementation clarifications (2026-12-02)

| # | Topic | Decision |
|---|-------|----------|
| D36 | Resync jump | Under speech-follow, if the speaker is >20 words ahead of the display (skipped a section), the display jumps to them. This is a re-sync, not a speed-up, so D6 still holds. |
| D37 | Markdown parsing | Own small parser instead of `swift-markdown`: no dependency, keeps source line per word for editor jump. |
| D38 | Phrase ORP | In phrase mode the fixation letter is the ORP rule applied to the whole phrase, snapped to the nearest letter. |
| D39 | Pedal keys | PageUp/PageDown/arrows step paragraph (Scroll) or phrase (RSVP) while Sightline is frontmost and no text field has focus; global capture of PageUp/PageDown is opt-in. |
| D40 | Telemetry key | Aptabase app key is a build setting (`SIGHTLINE_APTABASE_APP_KEY`), empty by default; builds without it cannot send anything. |

### Spec reconciliation (2026-12-05)

| # | Topic | Decision |
|---|-------|----------|
| D41 | Voice-following | Shipped in the macOS build (D5, D6, D17, D36). The requirements record it as shipped, no longer an open control. |
| D42 | Stage directions | Bracket cues are the canonical delivery-direction syntax (canonical form superseded by D49; bracket cues stay readable). HTML-comment stage directions (D11) stay valid input: the parser reads any stage direction already in a script and normalizes it to a cue or director note, and never speaks or drops one (#67). Exact HTML-comment mapping is open. |
| D43 | Import picker | On import the writer picks how a script is read: Auto-detect (default), Broadcast conventions, SSML, Audio tags (ElevenLabs) or Audio tags (Google). A chosen profile skips detection; Auto-detect shows its guess for one-tap correction (#44, #45). |
| D44 | HTML-comment stage directions | Confirmed mapping for D42: a comment whose content matches the cue vocabulary becomes a cue; any other comment becomes a director note (hidden by default). Never spoken or dropped (#67). Whether comments stay valid for authors long term is open. |
| D45 | Cue vocabulary | Layered lookup (writer terms, active profile, Sightline core list) with synonyms mapped to one canonical cue. Parentheses and HTML comments are matched strictly; any `[word]` is a cue (bare brackets are cues only where the active profile reads them, D50). Matches count toward the load notice with a one-tap spoken-text override. Vendor tag lists are not copied wholesale (open-ended, vendor-specific); profiles map their tags onto the core cues (#14). |
| D46 | HTML comments long term | HTML-comment stage directions are a supported authoring form long term, not only a compatibility path (D42, D44, #67). |
| D47 | Source of truth | The requirements and decisions in this repo (`docs/`) are canonical, and changes go through pull requests. The Google Doc copies are superseded (last v0.61) and are not updated. |
| D48 | Google tag forms | The Audio tags (Google) profile reads both square-bracket (Gemini 3.1, 2.5) and angle-bracket (Gemini 3.8) tags on import and maps either to the same cues. No per-model split: Sightline never drives a speech engine (#43, #48). |
| D49 | Sightline markup | Sightline owns a first-class, documented markup format with its own specification in `docs/` (`Sightline-Markup-Spec`), open to community input through pull requests. The native cue delimiter is `{@ ... @}`. It does not collide with Markdown readers; the known overlap is Javadoc-style inline tags `{@link}`, accepted because scripts do not live in code comments. Considered and set aside: `[ ]`, `< >`, `*`, `{#`, `~~`, `(( ))`, `\|\|`, `{:` (kramdown), `{\|` (MediaWiki), `\|:`, `{!`. Replaces bracket cues as the canonical form (D42); square-bracket cues stay readable through profiles; the `{warm}` alias is dropped. The conflict review was informal (#74). |
| D50 | Square brackets | Square brackets are cues only when the active profile reads them (Broadcast conventions, ElevenLabs and Google audio tags). In a native Sightline-markup file a bracketed word is plain text. Settles the Gemini 3.8 speaker-label case (D45, D48, D49, #74). |
| D51 | Cue and mark placement | Scroll draws cues and marks inline with the script text, as existing prompters do. RSVP and PRISM draw them in a layer above the text, never as words in the stream. Exact glyphs and the RSVP on/off default stay open (#16, #26). |
| D52 | Cue and mark styling | Cue and mark notation is set in a smaller typeface than the script text, in every mode, so it is not mistaken for words to be read. It also has a distinct color, but color is never the only signal (size, weight or style, and position carry it too), and the palette is checked for color-vision deficiencies (#16). |
| D53 | Rise and fall glyphs | Rise is ↗ and fall is ↘, the diagonal arrows used for global rise and fall in the IPA. Straight arrows ↑ and ↓ (a marked pitch jump on one word, as in conversation-analysis transcripts) are reserved post-v1. Drawn as text, not emoji. How a writer types them in markup is open (#16, #74). |
| D54 | Stress forms | Stress is Markdown bold or ALL CAPS, one level for now (levels reserved). Underline is removed as a stress form: standard Markdown has no underline syntax. Italics is reserved (D55). Other kinds of emphasis (louder, slower, pause, pitch) use cues, pauses and the rise and fall arrows, not more stress variants (#16, #74). |
| D55 | Italics reserved | Italics is reserved in Sightline markup for a future, distinct form of emphasis, because emphasis has several forms (pitch, loudness, duration, pause; phrasal versus contrastive stress). Until defined it carries no delivery meaning. Rich-text import is not on the roadmap, so underline has no import path either. The markup spec cites the voice-coaching and prosody sources (#16, #74). |
| D56 | Typing rise and fall | A writer types rise and fall as cues inside the native delimiter, `{@rise@}` and `{@fall@}`. The arrows ↗ and ↘ (D53) are how they display. Which word the mark attaches to, and whether the arrows are also accepted as typed input, are open (#16, #74). |
| D57 | Mark attachment | A rise or fall mark applies to the word that follows it, as the IPA places its arrows before the syllable they describe. In `The deal closes {@fall@} tomorrow.` the fall is on "tomorrow". The arrows are display only (D58). |
| D58 | Arrows are display only | The rise and fall arrows ↗ and ↘ are how marks display, not input. A writer does not type them (there is no key for them) and the parser does not read them as marks; the only typed forms are `{@rise@}` and `{@fall@}` (D56, #16, #74). |

### AI coaching (2026-12-05)

| # | Topic | Decision |
|---|-------|----------|
| D59 | No live coaching | Nothing coaching-related is shown in the prompter during a take: no nudges, warnings or indicators. Coaching happens before a take (script review) and after it (reports). Live nudges were considered and rejected as confusing. |
| D60 | Coaching build order | Four parts, built in order: (1) pacing report on every run, (2) Record Take with video, gaze and the take review, (3) script review, (4) progress across takes. Each part is designed before it is built. |
| D61 | Pacing on every run | Every run records pacing data from the microphone already used for voice pacing (aligned word times, pauses, skips, ad-libs, stumbles, level; never audio), on device, with a setting to turn it off. Reports wait in a per-script takes list; nothing pops up after a live run. |
| D62 | Record Take and take review | A Record Take action (independent of the Rehearse preset; works with any preset, renamed 2026-12-09) records video and gaze as well, on device, for review only (not publishing). Gaze is rehearsal-only (iOS cameras are single-app; live gaze on macOS deferred, opt-in). Gaze measures glances away and reading sweep after a short calibration. The take review shows the video with the prompter strip replayed over it from recorded positions, a pace-colored timeline with clickable markers, and the marked script below. |
| D63 | Script review | Writer-initiated review before a take using the configured AI provider: flags hard-to-say lines and long sentences, suggests breath and emphasis marks for acceptance, and optionally drafts likely audience questions. It flags; it does not rewrite. |

### Pending inputs

- Aptabase app key (create app at aptabase.com or self-host) — unblocks telemetry delivery (D32).

Environment facts (2026-12-02): macOS 27.2.1, Xcode 27.2, GitHub CLI signed in as `thom-preemptive`, no code-signing identities in keychain.

## Open questions

_Tracked in conversation rounds._
