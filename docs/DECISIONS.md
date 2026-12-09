# Teleprompter — Design Decisions

Version 0.12 · 2026-12-09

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
| D42 | Stage directions | Bracket cues are the canonical delivery-direction syntax. HTML-comment stage directions (D11) stay valid input: the parser reads any stage direction already in a script and normalizes it to a cue or director note, and never speaks or drops one (#67). Exact HTML-comment mapping is open. |
| D43 | Import picker | On import the writer picks how a script is read: Auto-detect (default), Broadcast conventions, SSML, Audio tags (ElevenLabs) or Audio tags (Google). A chosen profile skips detection; Auto-detect shows its guess for one-tap correction (#44, #45). |
| D44 | HTML-comment stage directions | Confirmed mapping for D42: a comment whose content matches the cue vocabulary becomes a cue; any other comment becomes a director note (hidden by default). Never spoken or dropped (#67). Whether comments stay valid for authors long term is open. |
| D45 | Cue vocabulary | Layered lookup (writer terms, active profile, Sightline core list) with synonyms mapped to one canonical cue. Parentheses and HTML comments are matched strictly; any `[word]` is a cue. Matches count toward the load notice with a one-tap spoken-text override. Vendor tag lists are not copied wholesale (open-ended, vendor-specific); profiles map their tags onto the core cues (#14). |

### Round 5: PRISM, placement cycle, AI assist (2026-12-03)

| # | Topic | Decision |
|---|-------|----------|
| D64 | Prompter placement | ⌃⌥P cycles **Docked** (below the menu bar, default) → **Top edge** (flush with the screen top, covering the menu bar) → **Hidden** → Docked. Docked/Top is remembered across launches; each placement keeps its own saved frame per display. On notch displays Top covers the menu bar with a black band and the text starts below the notch, so nothing sits behind the camera housing. |
| D65 | PRISM mode | Third display mode, **PRISM** (*Preemptive Reading In Serial Motion*): one word at a time with the RSVP fixation letter in red at the fixed center point, the previous word dimmed gray to the left and the next word gray to the right, same typeface and size, punctuation attached. Each advance slides the row left (~80 ms). Previous slot is empty at a paragraph start; next slot is empty on a paragraph's last word and during the paragraph beat. Always one word in the center; RSVP's words-per-chunk setting does not apply. Timing and voice pacing as RSVP (D15–D17). |
| D66 | Mode picker | Display mode is a drop-down (Scroll / RSVP / PRISM), not a segmented control. ⌃⌥M cycles the three. RSVP's small corner look-ahead preview is removed (superseded by PRISM). |
| D67 | AI providers | Optional AI script assist with three provider kinds: Apple Intelligence on-device (default, offline, nothing leaves the Mac), Anthropic API key, and any OpenAI-compatible endpoint (OpenAI, OpenRouter, local Ollama/LM Studio). API keys live in the macOS Keychain only. Chat subscriptions cannot be connected; only API keys. |
| D68 | AI privacy | Script text goes to a cloud provider only when the user presses an AI action, only to the provider they configured, after a one-time per-provider notice. Apple Intelligence and local endpoints stay on the machine. Telemetry never includes AI prompts, script text or responses. Amends the D31 "script text never leaves the device" rule for this explicit, user-initiated case. |
| D69 | AI workflow | Provider, keys and prompt templates are configured in **Settings → AI**. The editor has an **AI side panel**: pick a template, add an optional one-off instruction, then **Improve Selection** or **Improve Whole Script**. Results show as before/after with **Accept / Reject**; Accept is undoable (⌘Z). Nothing is overwritten automatically. |
| D70 | Prompt templates | Ten built-ins: Teleprompter readability (default), Business presentation, Sales call, Keynote / conference talk, Investor pitch, Video / YouTube, Webinar / training, Internal all-hands / announcement, Press statement / crisis communication, Tighten to time. All preserve Markdown and stage directions and optimize for speaking aloud. Templates can be edited, duplicated, deleted and added; built-ins can be reset. The selected template is the instruction sent to the model. |
| D71 | Shared core for iOS | One repo, no fork. Platform-neutral code (script model, RSVP/PRISM chunking, playback engine, pacer, settings, hotkey binding data, voice pacing, AI assist, telemetry) lives in the local Swift package `Packages/SightlineCore`, which builds for macOS and iOS and imports no AppKit or UIKit. Each app target keeps its own UI, windowing, input and update mechanism. CI builds the core for iOS to keep it that way. |
| D72 | iOS app shape | `SightlineMobile` is a SwiftUI `DocumentGroup` over a plain-text Markdown `FileDocument`, so the system document browser provides Files, iCloud Drive and other providers with no storage code of our own; the planned shared storage protocol is dropped (the Mac keeps its `DocumentStore`). Editor is a plain `TextEditor`; the prompter is a full-screen cover: tap toggles play, controls (mode, pacing, mirror, speed, size) show only while paused, hardware keys (Space/Return, arrows, Page Up/Down, as sent by Bluetooth page turners) step and toggle. The screen stays awake while prompting; leaving it pauses and releases the mic. Voice pacing uses a `playAndRecord`/`measurement` audio session that mixes with other apps so a camera app can record at the same time. The pacing indicator and scroll geometry are shared in core. AI assist on iOS is a sheet from the editor (selection or whole script, template, extra instruction, review before apply) with the same D68 rules; the rewrite runner and the AI settings form live in core and the Mac uses them too. Local model servers need `NSAllowsLocalNetworking` and a local-network usage string. An iOS Settings sheet (from the editor and the paused prompter) reuses the Mac's text, preset and RSVP sections, now shared in core. Not yet on iOS: telemetry (none is sent). |

### Pending inputs

- Aptabase app key (create app at aptabase.com or self-host) — unblocks telemetry delivery (D32).

Environment facts (2026-12-02): macOS 27.2.1, Xcode 27.2, GitHub CLI signed in as `thom-preemptive`, no code-signing identities in keychain.

## Open questions

_Tracked in conversation rounds._
