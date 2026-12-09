# **Sightline Requirements v0.82**

Dec 5, 2026 · @Thom Kozik

## **1. Overview**

Sightline is a teleprompter app for desktop and mobile with three display modes and a Markdown script format that carries delivery cues (tone, stress, pauses) alongside the words.

  - **Version: 0.83,** adds AI coaching (section 8A): a pacing report after every run, recorded rehearsals with a take review, a script review, and progress across takes. Status: desktop and mobile prototypes exist.
  - **Platforms:** macOS desktop, iOS (iPhone and tablet).
  - **Audience:** anyone who reads from a prompter: news and broadcast talent, presenters, video creators, executives, voice-over artists.
  - **Core differentiator:** presenter sees how to say the next word, not just which word. Standard prompters show words only.
  - **Source of truth:** this file in the repository (`docs/`). Changes go through pull requests. The Google Doc copies, last v0.61, are superseded and are not updated.

**Design principles**

  - Stay close to existing prompter and newsroom notation. Our own syntax only fills gaps where no convention exists.
  - Non-destructive. The raw Markdown is the source of truth. Parsing and display never alter the words.
  - Forgiving. A malformed marker degrades to plain text; it never breaks a script.
  - One token stream. Scroll, RSVP and PRISM all render from the same parsed output.
  - Calm, uncluttered display. Less markup beats more.

**Revision history**

|  |  |  |
| :-: | :-: | :-: |
| Version | Date | Change |
| 0.83 | 2026-12-09 | Named the coaching recording action Record Take, independent of the Rehearse preset; works with any preset (D62). Closed the naming open item. |
| 0.82 | 2026-12-05 | Added AI coaching (section 8A, D59–D63): pacing report after every run, recorded rehearsal with gaze and a take review, script review with likely audience questions, progress across takes. Nothing is shown in the prompter during a take. Updated section 10. |
| 0.81 | 2026-12-05 | The rise and fall arrows ↗ and ↘ are display only; a writer does not type them (D58). Updated section 3. |
| 0.80 | 2026-12-05 | A rise or fall mark applies to the word that follows it (D57). Updated section 3. |
| 0.79 | 2026-12-05 | Rise and fall are typed as cues, `{@rise@}` and `{@fall@}`, and shown as the arrows ↗ and ↘ (D56). Updated section 3. |
| 0.78 | 2026-12-05 | Italics reserved for a future form of emphasis; rich-text import is not on the roadmap (D55). Updated section 3. |
| 0.77 | 2026-12-05 | Stress is Markdown bold or ALL CAPS. Underline is removed as a stress form because standard Markdown has no underline syntax; italics stays undecided (D54). Updated section 3. |
| 0.76 | 2026-12-05 | The markup specification (now v0.5) reserves stress levels for future expansion and lists italics as open. The reference to it no longer names a version. |
| 0.75 | 2026-12-05 | The markup specification (now v0.4) carries citations, a reference-notations appendix and a references appendix. Reference updated. |
| 0.74 | 2026-12-05 | The markup specification (now v0.3) lists the straight arrows ↑ and ↓ as reserved. Reference updated. |
| 0.73 | 2026-12-05 | Rise and fall glyphs: diagonal arrows ↗ and ↘ (D53); straight arrows ↑ and ↓ reserved post-v1 for a pitch jump on one word. Updated sections 3 and 10. |
| 0.72 | 2026-12-05 | Cue and mark styling: smaller typeface than the script text, distinct color, and color is never the only signal (D52). Updated section 5. |
| 0.71 | 2026-12-05 | Placement of cues and marks: inline in Scroll; above the text in RSVP and PRISM (D51). Updated section 5 and the open items. |
| 0.70 | 2026-12-05 | Square brackets are cues only where the active profile reads them; in native Sightline markup a bracketed word is plain text (D50). Updated section 3 and the open items. |
| 0.69 | 2026-12-05 | Sightline markup is a first-class, documented format with its own specification (the latest `Sightline-Markup-Spec-v*.md` in this folder, #74). Native cue delimiter is `{@ @}` (D49); square-bracket cues stay readable through profiles; the `{warm}` alias is dropped. Updated sections 3 and 10; examples elsewhere still show square brackets until the markup spec settles. |
| 0.68 | 2026-12-05 | Google audio-tags profile accepts both square-bracket and angle-bracket tags on import and maps either to the same cues; no per-model split (D48). Updated sections 3A and 10. |
| 0.67 | 2026-12-05 | Source of truth: this repository copy is canonical. The earlier Google Doc copies (last v0.61) are superseded and are not updated. Updated section 1. |
| 0.66 | 2026-12-05 | Section 3: HTML-comment stage directions stay a supported way to write directions long term, not only a compatibility path. Closed the matching open item in section 10. Updated sections 1, 3, 10. |
| 0.65 | 2026-12-05 | Section 3: cue vocabulary defined. Layered lookup (writer terms, active profile, Sightline core list), strict matching in parentheses and HTML comments, any word in brackets, matches counted in the load notice with a one-tap override. Draft core list added. Updated sections 1, 3, 10. |
| 0.64 | 2026-12-05 | Section 3: an HTML-comment stage direction becomes a cue when its content matches the cue vocabulary, and a director note otherwise (confirmed). Updated sections 1, 3, 10. |
| 0.63 | 2026-12-05 | Section 3A: import picker with five options, Auto-detect (the default) plus the four built-in profiles; choosing a profile skips detection. Updated sections 1, 3A, 10. |
| 0.62 | 2026-12-05 | Reconciled with the shipped macOS build. Voice-following recorded as shipped (section 6, section 10). Bracket cues confirmed as the canonical syntax, and stage directions already in a script, such as HTML comments, are read on ingest and normalized to a cue or director note (sections 3 and 10). Updated sections 1, 3, 6, 10. |
| 0.61 | 2026-12-04 | Inserted measured SSML examples for the three section 11 fixture slots. Removed copyright notes and memory-hypothesis disclaimers. |
| 0.6 | 2026-12-03 | Confirmed fixture slot 3 source as Andor season 1, episode 10. Updated section 11 and section 10. |
| 0.5 | 2026-12-03 | Section 11: defined the developer fixture format and three fixture slots (The King's Speech, Barbie, Andor) with markup plans. Transcripts are added locally, not stored in the spec. Updated section 10. |
| 0.4 | 2026-12-03 | Added section 11: built-in sample script (Mark Antony speech, two deliveries) and developer-only test fixtures from two recent films. Updated section 10. |
| 0.3 | 2026-12-03 | Roadmap: security scan for prompt injection on profile import. Import validation and template preview, plus the duplicate-and-edit profile editor, in v1. Profile sharing and signed publishers post-v1. Draft profile schema with example. Updated section 3A and section 10. |
| 0.2 | 2026-12-03 | Added markup style profiles (section 3A): SSML, audio tags and broadcast conventions; auto-detect on import; selectable AI output style; non-destructive versioned output; profile import and management. Updated sections 3, 4, 8, 9, 10. |
| 0.1 | 2026-12-03 | First draft. |

## **2. Display modes**

Sightline ships three modes that all read from the same parsed script; the user switches between them freely, mid-script if needed.

|  |  |  |  |
| :-: | :-: | :-: | :-: |
| Mode | What it is | Strength | Weakness |
| Scroll | Traditional vertically scrolling text. | Familiar; full phrasing and context visible. | Eye travel; reader loses place. |
| RSVP | Rapid serial visual presentation: one word at a time at a fixed focus point. | Fast, compact; fixes eye position. | No lookahead; no way to see tone or emphasis coming. |
| PRISM | Hybrid ticker under the camera: RSVP focus plus context words either side. | Fast like RSVP, with lookahead and tone cues. | New to users; needs good cue rendering. |

**PRISM ticker layout**

  - Horizontal ticker pinned to the top of the screen, directly below the camera, so the reader's eyes stay near the lens.
  - Three words across: previous word (left), current word (center), next word (right).
  - Center word: white on black, standard RSVP style, with a single letter highlighted in red as the focal anchor (optimal recognition point).
  - Left and right words: dimmer version of the same text.
  - As each word is spoken, the ticker advances so the next word moves through the center point.
  - Cue layer (see section 5): tone cues and marks render as a separate visual layer above the upcoming word, never as words in the stream.

**Requirements**

  - Mode switch available from the main screen in all three modes.
  - Mode choice is independent of cue toggles (section 6).
  - Position in the script is preserved when switching modes.

## **3. Markup syntax**

Scripts stay plain Markdown. The native cue syntax is `{@ ... @}`, defined in its own specification (the latest `Sightline-Markup-Spec-v*.md` in this folder). The parser also reads square-bracket cues and common prompter conventions so an existing newsroom script pastes in and works. Every notation normalizes to the same internal cue or mark, so display modes never care which form produced it.

|  |  |  |
| :-: | :-: | :-: |
| Input form | Meaning | Source |
| `{@warm@}`, `{@slower@}`, `{@smile@}` | Tone or delivery cue, scoped per section 5 | Native (Sightline markup, D49) |
| \\\[warm\\\], \\\[slower\\\], \\\[smile\\\] | The same cue in square brackets, as in broadcast and audio-tag scripts | Profile input |
| `{@x@}`, `{@end@}`, `{@natural@}` | Close current cue; return to natural voice | Native (Sightline markup, D49) |
| \\\[x\\\], \\\[end\\\], \\\[natural\\\] | The same close markers in square brackets | Profile input |
| `{@rise@}`, `{@fall@}` | Pitch rises or falls; displayed as ↗ and ↘ (D53) | Native (Sightline markup, D56) |
| (smile), (slow) | Same as bracket cue, only when the word is a recognized cue term | Convention |
| ... | Short pause | Convention |
| \\- or -- between words | Beat | Convention |
| / | Brief break | Convention |
| // | Longer break | Convention |
| \\\[pause\\\], \\\[beat\\\] | Explicit pause | Convention |
| ALL CAPS word | Stress, subject to acronym guards (section 7) | Convention |
| Markdown bold | Stress | Convention |
| ? . , | Intonation carried by punctuation; no extra mark added | Convention |
| SOT, VO, NAT, TAKE | Director notes: parsed, never spoken | Newsroom convention |
| `<!-- smile, slow down -->` | Stage direction already in an existing script: read on ingest and normalized to a cue or a director note; never spoken | Supported form (shipped macOS build) |

**Rules**

  - **Sightline markup.** Native cues are written `{@ ... @}`. Square brackets are cues only when the active profile reads them (D50): in a native Sightline-markup file a bracketed word is plain text, and the bracket profiles (Broadcast conventions, ElevenLabs and Google audio tags) translate their brackets into cues on import. The inner grammar and escaping are open (section 10, #74). Examples in the rest of this document still show square brackets and are converted as the markup specification settles.
  - **Link guard.** Where the active profile reads brackets, a bracket is a cue unless it is a Markdown link: \[text\](url) or \[text\]\[ref\]. Links render as plain text.
  - **Task-list guard.** \[x\] and \[ \] at the start of a list item are Markdown task items, not close markers.
  - **Parentheses.** Treated as cues only when the content matches the cue vocabulary. Otherwise it is spoken text, e.g. a parenthetical aside.
  - **Stray close.** A close marker with no cue open is ignored, not an error. A close where the cue would end anyway is also ignored.
  - **Director notes** are hidden from the presenter by default, with a setting to show them.
  - **Existing stage directions.** `{@ @}` cues are the canonical syntax (D49). A script that already carries stage directions in another form, such as HTML comments (`<!-- ... -->`, read by the shipped macOS build), brackets, parentheses or SOT/VO tags, loads with no edits. The parser classifies each direction as a cue (the content matches the cue vocabulary), a director note, or a pause, and normalizes it to the same internal form. Anything it cannot classify is kept as a director note and counted in the load notice (section 4). It is never spoken and never dropped. An HTML comment whose content matches the cue vocabulary becomes a cue; any other HTML comment becomes a director note. HTML comments remain a supported way to write stage directions long term, not only a compatibility path.
  - **Cue vocabulary.** Parentheses and HTML comments are checked against a cue vocabulary, looked up in layers like the glossary (section 7): the writer's own terms first, then the active profile's vocabulary (section 3A), then the Sightline core list. Synonyms map to one canonical cue, so slow, slower and slow down are the same cue. A parenthetical is a cue only when its whole content is cue terms, for example `(smile)` or `(smile, slow down)`; anything else is spoken text, such as `(see page 3)`. Where the active profile reads brackets, they are not checked against the vocabulary: any `[word]` is a cue, subject to the link and task-list guards. In native Sightline markup, brackets are plain text (D50). Every match made through the vocabulary counts toward the load notice (section 4), and the writer can mark it as spoken text with one tap. The vendor tag lists are not copied wholesale, because they are open-ended and differ by vendor; each profile maps its own tags onto the core cues.
  - **Draft core list** (starting set, to be finalized with parser tests). Tone: warm, friendly, upbeat, calm, gentle, serious, firm, urgent, sincere, sarcastic, playful, excited, somber, curious. Expression: smile, sigh, laugh. Pace: slow, faster, steady. Volume: softer, louder, whisper. Pause: pause, beat, short pause, long pause, breath.
  - **Stress forms (D54).** Stress is written as Markdown bold or ALL CAPS. Underline is not a stress form, because standard Markdown has no underline syntax. Italics is reserved for a future form of emphasis (D55) and carries no delivery meaning today. There is no rich-text import on the roadmap.
  - **Native tone and stress glyphs** are defined in the marker vocabulary. Rise and fall are the diagonal arrows ↗ and ↘ (D53), as in the IPA's global rise and fall, and a writer types them as `{@rise@}` and `{@fall@}` (D56). A mark applies to the word that follows it (D57). The arrows are display only; a writer does not type them (D58). The glyphs for stress and long pause are still open (section 10). Straight arrows ↑ and ↓ are reserved post-v1 for a marked pitch jump on one word. The arrows are drawn as text, not emoji, using the text-style variation selector (U+FE0E).

The parser reads these forms through the active style profile (section 3A). The AI pass (section 8) writes whichever output style the writer selects.

## **3A. Markup style profiles**

Sightline reads and writes three markup style families, each defined by a profile, so the parser, the AI pass and the style picker all work from one definition.

**Style families**

|  |  |  |  |
| :-: | :-: | :-: | :-: |
| Family | What it is | Example | Notes |
| Broadcast script conventions | Traditional prompter copy notation: caps, ellipses, dashes, slashes, bracket or parenthetical direction, SOT and VO tags | \\\[warm\\\], //, WORD | No formal standard; called house style in newsrooms. Detailed in section 3. |
| SSML | W3C structured XML markup for speech synthesis: breaks, emphasis, speaking rate, pitch, phonemes | \\\<break time="1s"/\\\> | Used by engines such as Amazon Polly and Azure Speech, each with its own extensions. |
| Audio tags | Inline natural-language cues in square brackets that direct emotion, pace and delivery in expressive voice models | \\\[whispers\\\], \\\[excited\\\] | Closest thing to an established name; no formal standard. Tag vocabularies differ per vendor (for example Eleven v3 and v4, Gemini 3.1 Flash TTS). |

**Built-in profiles.** One profile per style, four to start: Broadcast conventions, SSML, Audio tags (ElevenLabs), Audio tags (Google). Audio tags are one syntax family with a profile per vendor, because the tag dictionaries differ. A new vendor is a new profile file, with no parser changes. **Audio tags (Google) reads both bracket forms.** Google's published docs show square-bracket tags for Gemini 3.1 and 2.5 Flash TTS and angle-bracket tags for Gemini 3.8 Flash TTS (checked 2026-12-05). Sightline reads these tags only on import and never sends text to a speech engine, so the profile accepts either form and maps it to the same cues, with no per-model split.

**What a profile contains**

  - Name, id and schema version.
  - How to recognize its marks (patterns).
  - How each mark maps to token attachments: cue, stress, tone, pause, pronunciation hint.
  - The allowed vocabulary the AI may emit.
  - The instruction template for the AI pass.

**One profile, three uses.** The parser uses it to read input, the AI pass uses it to write output, and the style dropdown is the picker.

**Import and detection**

  - **Import picker.** On import the writer chooses how the script is read from five options: **Auto-detect (the default)**, Broadcast conventions, SSML, Audio tags (ElevenLabs) and Audio tags (Google). Custom profiles are listed after the built-ins. Choosing a profile skips detection and parses with it. Auto-detect runs the detection below and shows its guess for one-tap correction. The same picker is the style dropdown used later for AI output (section 8).
  - Auto-detect the family on import. Angle-bracket tags such as break and emphasis mean SSML. Lowercase bracketed words such as whispers or excited mean audio tags. Caps for stress, slashes, ellipses and parenthetical directions mean broadcast conventions.
  - Show the guess (for example "Looks like broadcast style") and let the writer correct it with one tap.
  - Mixed script: report the mix, let the writer pick the dominant style, and still parse the minority marks.
  - Detection finds the family, not always the vendor: a bracketed whisper looks the same in every audio-tag dialect. The writer confirms the vendor on import or sets a default.
  - Bracket-only cues such as \[warm\] are valid in both broadcast conventions and audio tags, so treat them as ambiguous and ask.
  - The detected input style tells the AI pass its starting point, so the prompt can say convert from style A to style B.

**Output style and the source script**

  - The AI pass has an output style setting, separate from what the parser accepts. The writer picks any profile.
  - The source script is never modified. The pass writes a new version in the chosen style, saved alongside the source and linked to it for compare or revert.
  - Naming: script name, style, version, for example Script-broadcast-v1. The version increments on every regeneration.
  - Each regeneration starts from the source, not from a previous generated version, so nothing compounds. Marks already in the source are carried over, translated to the target style (to confirm, section 10).
  - The strip-the-markup check (section 4) applies to every output style.
  - Sightline's own display marks, such as PRISM arrows and tints, derive from the parsed tokens, so the ticker works whichever style the file uses.

**Managing profiles**

  - Built-in profiles are read-only. Customizing makes a copy.
  - Profiles are declarative data only: patterns, mappings and prompt text. Never executable code, because imported files are untrusted.
  - Every profile carries a schema version so older files keep working as the format evolves.
  - Profiles live in the synced user library next to the glossary (section 9).
  - Creation paths: import a structured JSON profile file (v1); duplicate a built-in and edit the copy (v1) in a form editor with a raw JSON view and a test pane where pasted sample text shows how it parses; share profiles as single files, then through a published library (post-v1).
  - Later idea: the AI drafts a profile from pasted vendor tag documentation, and the user reviews it before saving.
  - House-style presets (post-v1) are simply custom broadcast profiles.
  - Post-v1: export a parsed script to any profile's format directly, without the AI pass.

**Import validation and security**

  - **v1:** every imported profile is validated against the published schema before it is accepted. Bad files are rejected with a plain explanation.
  - **v1:** a profile includes an instruction template for the AI, so an imported profile shows that template for review before it can be activated. No one runs hidden instructions unknowingly.
  - **Roadmap, post-v1:** a security scan on every profile import that checks for prompt injection in the instruction template and any other free-text field. Suspicious content is flagged or blocked, and the profile stays inactive until it passes the scan and the user confirms.
  - **Roadmap, post-v1:** profile sharing starts with export as a single file, then a published library with versioned profiles and signed publishers.

**Profile schema (draft, illustrative)**

The final schema is published as a JSON Schema file so the build and users have a concrete target (open item, section 10). Shape of an audio-tag profile:

{  
  "schemaVersion": 1,  
  "id": "audio-tags-elevenlabs",  
  "name": "Audio tags (ElevenLabs)",  
  "family": "audio-tags",  
  "vendor": "elevenlabs",  
  "recognize": { "open": "\[", "close": "\]", "case": "lowercase" },  
  "marks": {  
    "whispers": { "attach": "cue", "value": "whisper" },  
    "excited": { "attach": "cue", "value": "excited" },  
    "shouts": { "attach": "cue", "value": "shout" }  
  },  
  "aiVocabulary": \["whispers", "excited", "shouts"\],  
  "aiTemplate": "Insert only the tags listed in aiVocabulary. Never change, add or remove words."  
}

## **4. Parser**

The parser runs automatically on load and on every edit, builds an in-memory token stream from the raw Markdown, and never modifies the file.

**Token model**

  - The speaking stream is a list of word tokens. Anything that is not a word never enters it, so cues cannot be spoken by RSVP or counted in timing.
  - Each word token carries optional attachments: active cue, stress flag, tone mark (rise or fall), pause-after (short, brief, long), pronunciation hint, glossary treatment.
  - Director notes and Markdown structure (headings, front matter) live outside the speaking stream.

**Requirements**

  - Parse at load, automatically. Re-parse on each edit; it must be fast enough to feel instant on a long script.
  - Raw Markdown is the source of truth. The token stream is derived and disposable.
  - Tolerant: a malformed marker becomes plain text, never an error.
  - Toggles hide rendering only. The parser always runs, so word count and timing do not shift when cues or marks are toggled.
  - **Round-trip test.** Stripping all markup from the script must return exactly the original words. This is a build-time test and the validation check for AI output (section 8).
  - **Load notice.** If the parser guessed at anything (ambiguous all-caps word, malformed bracket), show a small non-blocking notice with a count. No modal, no silent guessing.
  - Front matter is read for the per-script glossary (section 7) and is excluded from the speaking stream.

The parser interprets marks through the active style profile (section 3A), chosen by auto-detection on import or by the writer.

## **5. Cue scoping and rendering**

A cue applies from where it is written until the next cue, the end of the sentence, or an explicit close, whichever comes first. Cues never nest: a new cue replaces the current one.

**Scope rules**

  - Single-cue form ends quietly at sentence end. This is the default and what the AI pass mostly produces.
  - Explicit close (\[x\]) drops back to natural voice mid-sentence.
  - Carrying a cue across several sentences needs a deliberate, distinct form so the default stays safe. Syntax is open (section 10).
  - Every word inside the span is stamped with the active cue by the parser.

**Rendering by mode**

|  |  |  |
| :-: | :-: | :-: |
| Mode | Cues | Marks (stress, rise, fall, pause) |
| Scroll | Inline, in a smaller typeface and a contrasting color, visually distinct from script text | Inline treatment on or beside the word |
| RSVP | Label above the word or chunk, the same layer as PRISM. Off by default; available for consistency | Drawn above the word when on |
| PRISM | Label above the upcoming word, one word of lookahead | Small glyph above the word, or a baseline shift (exact treatment open) |

**Placement rule (D51).** Scroll draws cues and marks inline with the script text. RSVP and PRISM draw them in a layer above the text, never as words in the stream. This matches how existing prompters show directions (inline, often in brackets or parentheses) for Scroll; above-the-text is a Sightline design choice for the single-word modes.

**Styling rule (D52).** In every mode, cue and mark notation is set in a smaller typeface than the script text, so it is not mistaken for words to be read. It also has a distinct color, but color is never the only signal: size, weight or style, and position carry the distinction too, so it holds up for people with color-vision deficiencies. The palette is checked against the common types of color blindness.

**PRISM cue layer**

  - Cue label sits above the next word, in a small contrasting style, so it reads as direction and not as script. It is never a word slot in the ticker and never counts toward speaking.
  - Appears one word early, so the presenter shifts tone before the word arrives.
  - Label shows once at the start of the span. A subtle color tint or small tick on following words signals the tone is still in force.
  - When the span ends, the tint drops. An explicit close shows a brief neutral tick above the next word so the change reads as intentional, not a glitch.
  - Cues are short: one word or one glyph. No phrases mid-ticker.
  - Pronunciation hints (section 7) show in this layer on first occurrence of the word only.

## **6. Controls and toggles**

Cues and marks are two independent toggles on the main screen, one tap away, remembered separately for each display mode.

  - **Cues toggle:** the bracket tone labels (\[warm\]).
  - **Marks toggle:** stress, rise, fall and pause marks. Some presenters want marks without label clutter.
  - **Director notes toggle:** show or hide SOT, VO, NAT, TAKE. Off by default.
  - **Per-mode memory:** each mode remembers its own toggle state. Expected pattern: cues on in Scroll for rehearsal, off or minimal in PRISM for the live take. RSVP offers the toggles for consistency, though few users will enable cues there.
  - **Hide only.** Toggling changes rendering, never parsing, word count or timing.
  - **Presets:** named presets, starting with Rehearse and Live, bundle toggle and display settings. One tap applies a preset. Preset definitions sync across devices; which preset is active stays local to each device (section 9).
  - **Acronym and stress override:** long-press or right-click an ambiguous word to set its treatment (section 7).
  - **Voice-following (shipped in the macOS build):** on-device speech recognition follows the reader and advances the text. The manual speed setting is the ceiling: the voice can slow or pause the display, never speed it up, and if the reader skips ahead the display jumps to them (DECISIONS D5, D6, D17, D36). Works in Scroll and RSVP; PRISM support is tracked separately.

## **7. Glossary and acronym handling**

All-caps is a stress convention, so the parser needs to tell stress from acronyms. When in doubt it treats the word as an acronym and leaves it unmarked, because a missed stress costs less than a false one.

**Heuristics, applied in layers**

1.  **Dictionary:** glossary lookup first (below). Known terms are never flagged as stress.
2.  **Length:** all-caps tokens of 1 to 4 letters default to acronym. Longer all-caps words default to stress.
3.  **Context:** if most of a line is in caps, treat it as a heading or shout, not word-level stress.
4.  **Writer override:** explicit treatment set by the writer (below).
5.  **Spaced letters:** F B I is kept as spoken-letter tokens, shown as typed.

**Glossary entry**

|  |  |
| :-: | :-: |
| Field | Values |
| Term | The word or acronym as written |
| Treatment | Acronym, stress, or ignore |
| Pronunciation hint (optional) | Spell out, say as a word, or a phonetic respelling such as NASS-uh |

Entries also cover tricky names (guests, towns, products), not just acronyms.

**Layered lookup:** per-script glossary first, then the user library, then the built-in starter dictionary. The script glossary wins on conflict.

**Storage**

  - Per-script glossary lives in the script's front matter and travels with the Markdown file, so a script behaves identically on every device.
  - User library lives in app settings and syncs across devices (section 9). Portable format (JSON) with a last-modified stamp per entry.
  - Built-in dictionary ships with the app.

**Writer interaction**

  - Long-press (mobile) or right-click (desktop) an ambiguous word: choose acronym or stress, then choose this script only or all scripts.
  - Explicit escape syntax forces a word to stress or not-stress inline. Exact syntax is open (section 10).
  - PRISM shows a pronunciation hint in the cue layer on the first occurrence only.
  - The AI pass reads the glossary and never marks a glossary term as stress.

## **8. AI delivery-marks pass**

An explicit, writer-initiated action inserts cues and marks into the script using the editor's AI integration. It changes only markup, never words, and the writer reviews every change before it lands.

**Flow**

1.  Writer taps an action such as "Add delivery marks" and picks an output markup style (section 3A), delivery tone and density.
2.  Model returns the script with markup inserted.
3.  App validates: stripping markup from the output must equal the original text exactly (round-trip test, section 4). Any mismatch rejects the result.
4.  Writer sees a diff or preview and accepts, rejects, or tweaks individual marks.

**Model constraints**

  - Fixed vocabulary only: the allowed marks and tags of the chosen output profile (section 3A). No free-form rewriting.
  - Never touch words, spelling, punctuation or line order.
  - Sparing by default. Mark only where the default reading would go wrong: contrasts, lists, questions not phrased as questions, a needed shift in tone. At most one stress per phrase.
  - Do not mark rise or fall where punctuation already makes it obvious.
  - Never mark a glossary term as stress. Respect existing glossary treatments and pronunciation hints.
  - Do not duplicate or override marks the writer already placed.
  - Prefer sentence-scoped cues. Use explicit close only when a mid-sentence shift is needed.

**Writer controls**

  - **Delivery tone:** conversational, authoritative, warm (more can follow). The same sentence is marked differently per style.
  - **Density:** light, medium, heavy. Default light.
  - **Output:** AI marks are a first draft. Nothing is applied until accepted. The source script is never modified; the pass writes a new versioned file in the chosen output style.
  - **Scope:** whole script or a selected passage.

## **8A. AI coaching**

Sightline already hears the reader on device and aligns every spoken word to the script. Coaching builds on that: it shows how a script was delivered, line by line, and helps the writer fix the script before a take and the delivery after it. Coaching is about delivery, not rewriting (rewriting is the AI assist and section 8).

**Principles**

  - **Nothing in the prompter during a take.** No live nudges, warnings or indicators in the strip. Coaching happens before a take (script review) and after it (reports). (D59)
  - **On device.** Pacing data, video, gaze data and transcripts stay on the device and are never uploaded. Coaching notes are written by the on-device model. The only exception is a script review the writer runs with a cloud AI provider they configured, the same exception as the AI assist.
  - **Tied to the script.** Every finding points at a line of the script, not only at a time in a recording. This is the differentiator over generic speech coaches, which score a recording without knowing the script.

**Problems it targets** (from the product owner's own takes)

  - **Pacing:** rushing or dragging, unevenly across a script.
  - **Eye contact, two kinds:** looking away from the lens (notes, another window, one's own preview), and reading the strip too visibly (eyes sweeping side to side across each line).

**Build order** (D60). Four parts, each useful alone; each later part reuses the earlier ones.

1.  **Pacing report** (every run). #75
2.  **Record Take and take review.** #76
3.  **Script review.** #77
4.  **Progress across takes.** #78

**1. Pacing report**

  - Recorded on every run, from the microphone Sightline already uses for voice pacing. No camera, no extra cost. A setting turns recording off. (D61)
  - What a take records: per-word spoken times aligned to the script, pauses, skipped passages, ad-libs (speech that matches no script words), stumbles (repeats and restarts), and input level over time. Not audio.
  - The report: pace per section against the target speed, total run time against a target length, rushed and dragging stretches, pauses held or missed at pause cues and paragraph breaks, skipped and ad-libbed passages, and volume trailing off. Findings link to the script line.
  - A short coaching summary (two or three notes) written on device.
  - Takes appear in a list per script; nothing pops up after a live run.

**2. Record Take and take review** (D62)

  - A Record Take action, separate from Play, records video and gaze in addition to the pacing data, and opens the take review when it ends.
  - Gaze is recorded only in recorded takes. Record Take works with any preset, so a take can be practiced exactly as it will be delivered; it is independent of the Rehearse preset (section 6). On iOS the camera can belong to one app at a time, so live gaze is not possible there. Live gaze on macOS (where apps can share the camera) is deferred and would be opt-in.
  - A short calibration at the start (look at the lens, then each end of the strip) so gaze is measured as an angle, not guessed.
  - Gaze measures two things: **looking away** (each glance off the lens and strip: duration and the script line it happened on) and **reading sweep** (horizontal eye travel per line). A large sweep is reported with its likely cause and a fix, for example a narrower line width or PRISM, which the writer can apply in one step.
  - Video is for review, not publishing: modest quality, stored on device, a bounded number of takes kept per script; a take can be pinned to keep it.
  - **Take review layout (chosen):** the rehearsal video with the prompter strip replayed over it exactly as it was at each moment, drawn from recorded positions rather than a screen capture. Below the video: a timeline colored by pace, with markers for stumbles, looking away and rushing; clicking a marker seeks there. Below that: the script following playback, marking stumbles, skips and ad-libs. The coaching summary sits at the top.

**3. Script review** (D63)

  - Writer-initiated, before a take, using the configured AI provider. Flags rather than rewrites: tongue-twisters, number strings, acronyms and names that need a pronunciation hint (section 7), sentences too long for one breath.
  - Suggests breath and emphasis marks as stage directions the writer accepts or ignores, in the same review flow as section 8.
  - Optionally drafts likely audience questions, to help tighten the script or prepare for Q&A.
  - Can be offered from a take: a line that tripped the reader up repeatedly can be sent to the review.

**4. Progress across takes**

  - History per script: run time, pace, stumbles and glances away per take, and trends ("intro still rushed", "this line tripped you up in 3 of the last 4 takes").
  - Optional memorize mode that fades lines delivered cleanly. To be designed.

## **9. Sync and settings**

Content-like data syncs across a user's devices; display-like settings stay local, because a phone at arm's length and a Mac on a prompter rig need different values.

|  |  |  |
| :-: | :-: | :-: |
| Item | Syncs? | Reason |
| Scripts (Markdown files) | Yes | Plain files, portable |
| Per-script glossary | Yes, inside the file | Lives in front matter |
| User glossary library | Yes | Must behave the same everywhere |
| House preferences, default AI style | Yes | Content-like |
| Preset definitions (Rehearse, Live) | Yes | One tap gets the right setup on any device |
| Active preset choice | No | Depends on device role |
| Cue and mark toggles | No | Follow device role |
| Font size, scroll speed, mirroring | No | Device and rig specific |

**Requirements**

  - **Apple first:** iCloud for the library, presets and preferences; scripts stored as plain Markdown files in iCloud Drive. No account needed.
  - **Portable format:** library stored as JSON with a last-modified stamp per entry, so a non-Apple backend can be added later without a migration.
  - **Conflicts:** last write wins per entry.
  - **Offline-first:** everything works with no connection and syncs when one returns. Studios and venues have bad Wi-Fi.
  - **Parity:** a script opened on the phone parses and displays as it did on the desktop, given the same glossary.

Custom and imported style profiles (section 3A) live in the synced user library alongside the glossary. Built-in profiles ship with the app and are read-only.

## **10. Release staging, open items, acceptance**

v1 ships the parser, the cue and mark toggles, and the glossary; the AI pass, presets and sync follow.

**Staging**

|  |  |
| :-: | :-: |
| Stage | Scope |
| v1 | Three display modes, parser (sections 3 to 5), cue and mark toggles per mode, glossary with acronym handling (section 7), style profile schema with four built-in profiles for input parsing and auto-detect (section 3A), profile file import with schema validation and template preview, duplicate-and-edit profile editor (form, raw JSON view, test pane), built-in sample script (section 11), existing stage directions read on ingest (section 3), one default interpretation of conventions |
| Next | AI coaching parts 1 to 3 in order: pacing report, Record Take with take review, script review (section 8A); AI delivery-marks pass (section 8) with output style selection and versioned output files, Rehearse and Live presets, iCloud sync of library, presets and profiles (section 9) |
| Post-v1 | AI coaching progress across takes and memorize mode (section 8A), live gaze on macOS (opt-in), security scan for prompt injection on profile import, profile export as a single file, published profile library with versioned profiles and signed publishers, AI-drafted profiles from vendor docs, export to any profile format without the AI pass, house-style presets as custom broadcast profiles, curly-brace cue alias |

**Open items**

  - ☐ Marker vocabulary: native glyphs for stress and short and long pause (rise and fall are ↗ and ↘, D53), and their visual treatment in each mode (placement decided: D51).
  - ☐ Syntax for a cue that deliberately spans several sentences.
  - ☐ Inline escape syntax to force a word to stress or not-stress.
  - ☐ Final cue term list and synonym map. The basis is settled (section 3) and the draft core list is the starting set.
  - ☐ Controls not yet decided: flip (vertical) for glass rigs, and how the shipped scroll and RSVP speed, mirror and voice-following controls carry to iOS. Voice-following is shipped in the macOS build (section 6).
  - ☐ RSVP marks when enabled are drawn above the text (D51); the exact glyph and whether they are on by default are still open.
  - ☐ Density scale definition (light, medium, heavy) for the AI pass.

<!-- end list -->

  - ☑ AI coaching naming: the recording action is called Record Take and is independent of the Rehearse preset (D62, 2026-12-09).
  - ☐ AI coaching: whether on-device transcription keeps filler words ("um", "uh"); if not, filler detection needs separate audio analysis or is dropped (#80).
  - ☐ AI coaching: where the target length and target speed come from (script front matter, settings, or the first take).
  - ☐ AI coaching: how many takes are kept per script, and whether takes sync (video is large; the default is device only).
  - ☐ AI coaching: gaze accuracy on a Mac webcam without depth sensing, to be checked with a spike before part 2 is built (#79).

<!-- end list -->

  - ☐ Profile JSON schema: fields, pattern syntax, mapping to token attachments, prompt template slots, schema versioning.
  - ☐ Auto-detect rules and thresholds, including bracket-only scripts that are valid in both broadcast and audio-tag styles.
  - ☐ Confirm that marks already in the source are translated into the output style rather than dropped.
  - ☐ Confirm v1 scope: four built-in profiles, profile file import and the duplicate-and-edit editor (v0.1 had broadcast conventions only).
  - ☐ SSML dialect: which elements and vendor extensions the SSML profile supports.
  - ☐ Vendor tag lists for the ElevenLabs and Google profiles, and how profiles stay current as vendor vocabularies change.
  - ☐ Sightline markup specification: inner grammar, escaping, format name and versioning (#74).
  - ☐ Which bracket form the Google profile writes (the sample and the AI delivery-marks pass), and whether square-bracket speaker labels in multi-speaker Gemini scripts are told apart from cues on import.

<!-- end list -->

  - ☐ Security scan method for imported profiles: rule-based checks, model-based review, or both, and what is flagged versus blocked.
  - ☐ Final profile schema, published as a JSON Schema file with a worked example (draft in section 3A).
  - ☐ Trust and signing model for published profiles and publishers.

<!-- end list -->

  - ☐ Verify every audio tag in the sample against Google's current tag list.
  - ☐ Choose the exact excerpts (a few lines each) for the three fixtures.
  - ☐ Decide where developer fixtures live and how they are kept out of release builds.

**Acceptance criteria**

  - A script written with common newsroom notation (ellipsis, dashes, slashes, bracket directions, all-caps, SOT/VO) loads with no edits and renders correctly in all three modes.
  - Stripping all markup from any parsed script returns the original words exactly.
  - Toggling cues or marks changes no word count or timing.
  - A malformed or stray marker never throws an error and renders as plain text.
  - Markdown links containing brackets are never treated as cues.
  - `(smile)` becomes a cue; `(see page 3)` stays spoken text.
  - A script that already contains stage directions (HTML comments, brackets, parentheses or SOT/VO) loads with no edits; each direction becomes a cue or director note, and none is spoken or dropped.
  - An HTML comment that matches the cue vocabulary, such as `<!-- smile -->`, becomes a cue; one that does not, such as `<!-- check lighting -->`, becomes a hidden director note.
  - Acronyms like NASA and FBI are never marked as stress; longer all-caps words are.
  - PRISM shows the cue label above the next word one word early and drops the tint when the cue ends.
  - A script opened on desktop and mobile with the same glossary produces identical token streams.
  - An AI pass output that alters any word is rejected before the writer sees it.

<!-- end list -->

  - Importing a script marked in SSML, audio tags or broadcast conventions auto-detects the family and shows the guess; one tap corrects it.
  - A mixed-style import reports the mix, and minority marks are still parsed.
  - The import picker offers Auto-detect (preselected) and the four built-in profiles; choosing a profile skips detection.
  - Choosing an output style never modifies the source file. The output saves as a new version named script, style, version, and the version increments on regeneration.
  - For every output style, stripping markup from the output returns the source words exactly.
  - An imported profile file containing anything beyond declarative data is rejected; older schema versions still load.
  - Built-in profiles cannot be edited; customizing creates a copy.

<!-- end list -->

  - An imported profile shows its AI instruction template for review before activation; an invalid file is rejected with a plain explanation.
  - The profile editor's test pane shows how pasted sample text parses under the profile being edited.
  - Post-v1, when the import security scan ships: a profile whose text contains injected instructions is flagged or blocked and stays inactive.

<!-- end list -->

  - The built-in sample loads without edits and renders in all three modes; the Sincere and Sarcastic versions strip to identical words.
  - Developer test fixtures are absent from release builds.

## **11. Sample script and test fixtures**

Sightline ships one built-in sample script, Mark Antony's funeral speech from Julius Caesar, marked up in the Google audio-tags profile, and keeps modern film monologues as developer-only test fixtures.

**Built-in sample: Mark Antony's speech**

  - **Why this speech:** it is public domain, so it is safe to ship forever. It is built on irony, so where the emphasis lands changes the meaning. The refrain "Brutus is an honourable man" repeats and can carry sincere, sarcastic or scornful tones. It is long enough to exercise stress, rise, fall, pauses and cue changes.
  - **Two deliveries of the same words:** a Sincere version and a Sarcastic version, so a new user can switch between them and see how markup alone changes the meaning.
  - **Format:** Markdown in the Google audio-tags profile. Loads without edits and renders in Scroll, RSVP and PRISM.
  - **Round trip:** both versions strip to identical words (section 4 check).
  - **Tag names are illustrative.** Use only tags in Google's current published tag list, and verify each one before shipping.

Sincere delivery, excerpt:

\[warm\] For Brutus is an honourable man; \[short pause\] so are they all, all honourable men.

Sarcastic delivery, same words:

\[sarcastic\] For Brutus is an honourable man; \[short pause\] so are they all, \[slow\] all honourable men.

**Private test fixtures (developer only)**

  - Three fixture slots, each a short excerpt marked up in the Google audio-tags profile (table below).
  - Not shipped, not bundled in release builds, and kept out of repos and docs.
  - Purpose: regression tests for the parser, PRISM cue rendering and the AI pass.

  

|  |  |  |  |
| :-: | :-: | :-: | :-: |
| Slot | Source | Exercises | Markup plan (structure only) |
| 1 | The King's Speech (2010), climactic radio address | Pauses and breath marks | Pauses at phrase breaks, slow pacing, sparing stress on key words, falls at sentence ends, steady voice rather than big swings |
| 2 | Barbie (2023), America Ferrera's monologue | Build, rises, emotional arc | Rising tone across the run of contradictions, quickening pace, cue shift from frustrated to weary, a drop and a long pause before the close |
| 3 | Andor season 1, episode 10, Luthen Rael's monologue | Subtle tone with little volume | Quiet, controlled delivery, sparse stress, deliberate pauses, low falls, cue changes tied to shifts in meaning rather than volume |

### **Slot 1 — The King's Speech (measured SSML)**

\# King George VI's declaration-of-war broadcast, as performed in the film The King's Speech (2010) by Colin Firth — SSML timing & tonality

  

\#\# Source and analysis summary

  

\- \*\*Source video:\*\* \[The King's Speech - Colin Firth as King George VI (Britain enters World War Two)\](https://www.youtube.com/watch?v=zxew7HJS\_Zo) — channel: clafitzy (fan upload; no official studio clip found); length 4:48; 449,197 views

\- \*\*Clip offsets (from this video's start):\*\* speech starts 0:17.600 (17600 ms), ends 4:47.400 (287400 ms)

\- \*\*Average pause length (≥150 ms):\*\* 1554 ms (median 1200 ms, 100 pauses)

\- \*\*Longest pauses:\*\* 10400 ms after P08; 7200 ms after P02; 5100 ms after P07; 4400 ms after P17; 4200 ms after P14

\- \*\*Pitch:\*\* median F0 158.1 Hz; typical range (p10–p90) 127.8–185.0 Hz (6.4 st); extremes 110.1–221.2 Hz

\- \*\*Pacing:\*\*

  - Articulation rate 3.07 syll/s while speaking; 1.3 syll/s over the whole span including pauses (speech is 42.3% of the span).

  - 100 pauses ≥150 ms, average 1554 ms, median 1200 ms.

  - Faster phrases (≥+15%): P03, P04, P06, P09, P11, P12, P15, P16, P20, P22, P32, P33, P38, P40, P44, P45, P61, P62, P64, P69. Slower phrases (≤−15%): P14, P37, P48, P50, P53, P60, P66, P70.

\- \*\*Analysis type:\*\* full audio analysis (forced alignment + vocals-stem VAD + fused pitch), not captions-only. YouTube captions: 255/262 caption words matched; median |offset| 0.04 s, p90 0.10 s. Second upload (The Dollar Theater): median drift 0.01 s, max 0.12 s.

  

\#\# SSML

  

The film uses the 1939 broadcast wording, which is public domain, so the full speech text is included (transcribed from the audio through forced alignment to the film's abridged broadcast text).

  

\`\`\`xml

\<speak\>

  \<\!-- P01 17.60-18.70s --\> In this grave \<break time="2400ms"/\>

  \<\!-- P02 21.10-21.60s --\> \<prosody pitch="-23%"\>hour,\</prosody\> \<break time="7200ms"/\>

  \<\!-- P03 28.80-30.40s --\> \<prosody rate="+40%" pitch="-7%"\>perhaps the most fateful\</prosody\> \<break time="2300ms"/\>

  \<\!-- P04 32.70-33.80s --\> \<prosody rate="+50%" pitch="-7%"\>in our history,\</prosody\> \<break time="3200ms"/\>

  \<\!-- P05 37.00-37.90s --\> \<prosody pitch="+9%"\>I \<emphasis level="moderate"\>send\</emphasis\>\</prosody\> \<break time="1600ms"/\>

  \<\!-- P06 39.50-45.30s --\> \<prosody rate="+25%"\>to every household of my \<break time="2900ms"/\> peoples,\</prosody\> \<break time="3900ms"/\>

  \<\!-- P07 49.20-50.20s --\> both at \<emphasis level="moderate"\>home\</emphasis\> \<break time="5100ms"/\>

  \<\!-- P08 55.30-56.50s --\> \<prosody pitch="-9%"\>and overseas,\</prosody\> \<break time="10400ms"/\>

  \<\!-- P09 66.90-67.70s --\> \<prosody rate="+20%" pitch="-25%"\>this message,\</prosody\> \<break time="2400ms"/\>

  \<\!-- P10 70.10-73.90s --\> spoken with the \<emphasis level="moderate"\>same\</emphasis\> depth \<break time="900ms"/\> of feeling \<break time="1400ms"/\>

  \<\!-- P11 75.30-76.40s --\> \<prosody rate="+50%"\>for each one of you\</prosody\> \<break time="1300ms"/\>

  \<\!-- P12 77.70-79.70s --\> \<prosody rate="+30%"\>as if I were able to cross\</prosody\> \<break time="1000ms"/\>

  \<\!-- P13 80.70-81.80s --\> \<prosody pitch="+7%"\>your threshold\</prosody\> \<break time="1000ms"/\>

  \<\!-- P14 82.80-86.50s --\> \<prosody rate="-15%" pitch="-18%"\>and speak to you \<break time="1400ms"/\> myself.\</prosody\> \<break time="4200ms"/\>

  \<\!-- P15 90.70-92.00s --\> \<prosody rate="+25%" pitch="+11%"\>For the second \<emphasis level="strong"\>time\</emphasis\>\</prosody\> \<break time="800ms"/\>

  \<\!-- P16 92.80-94.50s --\> \<prosody rate="+50%"\>in the lives of most of us,\</prosody\> \<break time="1200ms"/\>

  \<\!-- P17 95.70-100.30s --\> \<prosody pitch="-18%"\>we are \<break time="1400ms"/\>\<\!-- voiced non-word sound 300 ms --\>\<break time="1600ms"/\> at war.\</prosody\> \<break time="4400ms"/\>

  \<\!-- P18 104.70-108.70s --\> \<prosody pitch="-9%"\>Over \<break time="200ms"/\> and over \<break time="1300ms"/\> again,\</prosody\> \<break time="1500ms"/\>

  \<\!-- P19 110.20-113.00s --\> \<prosody pitch="-11%"\>we have tried \<break time="900ms"/\> to find\</prosody\> \<break time="2700ms"/\>

  \<\!-- P20 115.70-116.70s --\> \<prosody rate="+30%" pitch="-8%"\>a peaceful\</prosody\> \<break time="1100ms"/\>

  \<\!-- P21 117.80-118.60s --\> \<prosody pitch="-16%"\>way out\</prosody\> \<break time="1200ms"/\>

  \<\!-- P22 119.80-121.10s --\> \<prosody rate="+50%" pitch="-13%"\>of the differences\</prosody\> \<break time="1300ms"/\>

  \<\!-- P23 122.40-123.90s --\> \<prosody pitch="-6%"\>between ourselves\</prosody\> \<break time="1200ms"/\>

  \<\!-- P24 125.10-126.10s --\> and those \<break time="1300ms"/\>

  \<\!-- P25 127.40-128.30s --\> \<prosody pitch="-18%"\>who are now\</prosody\> \<break time="1600ms"/\>

  \<\!-- P26 129.90-132.50s --\> \<prosody pitch="-18%"\>our \<break time="1300ms"/\> enemies,\</prosody\> \<break time="2300ms"/\>

  \<\!-- P27 134.80-138.00s --\> \<prosody pitch="+7%"\>but it has been \<break time="1200ms"/\> in vain.\</prosody\> \<break time="2200ms"/\>

  \<\!-- P28 140.20-143.60s --\> We have been forced into \<break time="300ms"/\> a conflict, \<break time="1300ms"/\>

  \<\!-- P29 144.90-146.30s --\> for we are called \<break time="500ms"/\>

  \<\!-- P30 146.80-149.80s --\> to meet the challenge of a principle \<break time="1200ms"/\>

  \<\!-- P31 151.00-153.20s --\> which, if it were to prevail, \<break time="800ms"/\>

  \<\!-- P32 154.00-155.10s --\> \<prosody rate="+20%" pitch="+8%"\>would be fatal\</prosody\> \<break time="500ms"/\>

  \<\!-- P33 155.60-157.50s --\> \<prosody rate="+35%" pitch="+16%"\>to \<emphasis level="moderate"\>any\</emphasis\> civilized order\</prosody\> \<break time="1400ms"/\>

  \<\!-- P34 158.90-159.90s --\> \<prosody pitch="-23%"\>in the world.\</prosody\> \<break time="1800ms"/\>

  \<\!-- P35 161.70-163.40s --\> \<prosody pitch="+7%"\>\<emphasis level="moderate"\>Such\</emphasis\> a principle,\</prosody\> \<break time="1300ms"/\>

  \<\!-- P36 164.70-165.50s --\> \<prosody pitch="+13%"\>stripped\</prosody\> \<break time="800ms"/\>

  \<\!-- P37 166.30-168.90s --\> \<prosody rate="-20%"\>of all \<break time="1000ms"/\> disguise,\</prosody\> \<break time="1300ms"/\>

  \<\!-- P38 170.20-171.20s --\> \<prosody rate="+30%" pitch="+6%"\>is surely\</prosody\> \<break time="800ms"/\>

  \<\!-- P39 172.00-172.80s --\> \<prosody pitch="+10%"\>the \<emphasis level="moderate"\>mere\</emphasis\>\</prosody\> \<break time="3900ms"/\>

  \<\!-- P40 176.70-178.10s --\> \<prosody rate="+15%"\>primitive doctrine\</prosody\> \<break time="800ms"/\>

  \<\!-- P41 178.90-179.80s --\> \<prosody pitch="+11%"\>that might\</prosody\> \<break time="2400ms"/\>

  \<\!-- P42 182.20-183.00s --\> \<prosody pitch="-18%"\>is right.\</prosody\> \<break time="1600ms"/\>

  \<\!-- P43 184.60-189.50s --\> For the \<emphasis level="moderate"\>sake\</emphasis\> of \<emphasis level="moderate"\>all\</emphasis\> \<break time="300ms"/\> that we ourselves \<break time="600ms"/\> hold dear, \<break time="1100ms"/\>

  \<\!-- P44 190.60-193.30s --\> \<prosody rate="+15%" pitch="+6%"\>it is \<break time="1000ms"/\> unthinkable\</prosody\> \<break time="800ms"/\>

  \<\!-- P45 194.10-195.50s --\> \<prosody rate="+15%"\>that we should refuse\</prosody\> \<break time="1300ms"/\>

  \<\!-- P46 196.80-197.50s --\> to meet \<break time="2100ms"/\>

  \<\!-- P47 199.60-200.50s --\> the challenge. \<break time="3100ms"/\>

  \<\!-- P48 203.60-209.10s --\> \<prosody rate="-30%" pitch="+14%"\>It is \<break time="300ms"/\> to this \<break time="500ms"/\> high purpose that I \<emphasis level="strong"\>now\</emphasis\>\</prosody\> \<break time="800ms"/\>

  \<\!-- P49 209.90-211.00s --\> \<prosody pitch="+11%"\>\<emphasis level="strong"\>call\</emphasis\>\</prosody\> \<break time="600ms"/\>

  \<\!-- P50 211.60-214.40s --\> \<prosody rate="-25%" pitch="+10%"\>my \<emphasis level="moderate"\>people\</emphasis\> \<break time="600ms"/\> at \<emphasis level="moderate"\>home,\</emphasis\>\</prosody\> \<break time="500ms"/\>

  \<\!-- P51 214.90-218.70s --\> \<prosody pitch="+12%"\>and my \<emphasis level="moderate"\>peoples\</emphasis\> \<emphasis level="moderate"\>across\</emphasis\> \<break time="1000ms"/\> the seas,\</prosody\> \<break time="700ms"/\>

  \<\!-- P52 219.40-220.40s --\> \<prosody pitch="+15%"\>who will \<emphasis level="moderate"\>make\</emphasis\>\</prosody\> \<break time="800ms"/\>

  \<\!-- P53 221.20-223.80s --\> \<prosody rate="-30%"\>our cause \<break time="800ms"/\> their own.\</prosody\> \<break time="1000ms"/\>

  \<\!-- P54 224.80-228.00s --\> I ask them \<break time="1100ms"/\> to \<emphasis level="strong"\>stand\</emphasis\> calm \<break time="1400ms"/\>

  \<\!-- P55 229.40-230.50s --\> and firm \<break time="1200ms"/\>

  \<\!-- P56 231.70-235.60s --\> \<prosody pitch="-6%"\>and united \<break time="300ms"/\> in this time \<break time="700ms"/\> of trial.\</prosody\> \<break time="1100ms"/\>

  \<\!-- P57 236.70-239.00s --\> \<prosody pitch="-8%"\>The \<emphasis level="moderate"\>task\</emphasis\> \<break time="500ms"/\> will be hard.\</prosody\> \<break time="1400ms"/\>

  \<\!-- P58 240.40-243.60s --\> There may be dark days \<break time="700ms"/\> ahead, \<break time="900ms"/\>

  \<\!-- P59 244.50-245.40s --\> and \<emphasis level="moderate"\>war\</emphasis\> \<break time="1200ms"/\>

  \<\!-- P60 246.60-250.10s --\> \<prosody rate="-20%" pitch="-12%"\>can no longer be \<break time="600ms"/\> confined\</prosody\> \<break time="500ms"/\>

  \<\!-- P61 250.60-251.80s --\> \<prosody rate="+35%"\>to the battlefield,\</prosody\> \<break time="900ms"/\>

  \<\!-- P62 252.70-254.80s --\> \<prosody rate="+25%" pitch="+13%"\>but we can \<emphasis level="moderate"\>only\</emphasis\> do the \<emphasis level="moderate"\>right\</emphasis\>\</prosody\> \<break time="1100ms"/\>

  \<\!-- P63 255.90-257.40s --\> as we \<emphasis level="moderate"\>see\</emphasis\> the right, \<break time="1200ms"/\>

  \<\!-- P64 258.60-259.80s --\> \<prosody rate="+35%" pitch="-7%"\>and reverently\</prosody\> \<break time="1200ms"/\>

  \<\!-- P65 261.00-261.80s --\> commit \<break time="800ms"/\>

  \<\!-- P66 262.60-266.60s --\> \<prosody rate="-20%"\>our cause \<break time="2400ms"/\> to God.\</prosody\> \<break time="2300ms"/\>

  \<\!-- P67 268.90-270.10s --\> \<prosody pitch="+18%"\>If \<emphasis level="moderate"\>one\</emphasis\> and \<emphasis level="moderate"\>all\</emphasis\>\</prosody\> \<break time="800ms"/\>

  \<\!-- P68 270.90-271.50s --\> we keep \<break time="1200ms"/\>

  \<\!-- P69 272.70-273.90s --\> \<prosody rate="+35%" pitch="+12%"\>resolutely\</prosody\> \<break time="400ms"/\>

  \<\!-- P70 274.30-276.80s --\> \<prosody rate="-20%" pitch="+7%"\>faithful \<break time="900ms"/\> to it,\</prosody\> \<break time="1000ms"/\>

  \<\!-- P71 277.80-278.30s --\> then, \<break time="2500ms"/\>

  \<\!-- P72 280.80-281.70s --\> \<prosody pitch="-6%"\>with God's help,\</prosody\> \<break time="2000ms"/\>

  \<\!-- P73 283.70-284.50s --\> \<prosody pitch="-13%"\>we shall\</prosody\> \<break time="2200ms"/\>

  \<\!-- P74 286.70-287.40s --\> \<prosody pitch="-13%"\>prevail.\</prosody\>

\</speak\>

\`\`\`

  

### **Slot 2 — Barbie (measured SSML)**

\# Gloria (America Ferrera), "It's literally impossible to be a woman" monologue, Barbie (2023) — SSML timing & tonality

  

\#\# Source and analysis summary

  

\- \*\*Source video:\*\* \[America Ferrera's Iconic Barbie Speech | Barbie | Max\](https://www.youtube.com/watch?v=CBqlDWHkdHk) — channel: HBO Max (official, verified); length 2:33; 2,157,361 views

\- \*\*Clip offsets (from this video's start):\*\* speech starts 0:00.900 (900 ms), ends 2:17.000 (137000 ms)

\- \*\*Average pause length (≥150 ms):\*\* 1184 ms (median 800 ms, 25 pauses)

\- \*\*Longest pauses:\*\* 4700 ms after P47 (includes breath); 3700 ms after P52; 3000 ms after P57; 2100 ms after P07 (includes breath); 2000 ms after P13 (includes breath)

\- \*\*Pitch:\*\* median F0 252.3 Hz; typical range (p10–p90) 195.3–325.2 Hz (8.83 st); extremes 124.7–370.1 Hz

\- \*\*Pacing:\*\*

  - Articulation rate 4.23 syll/s while speaking; 3.23 syll/s over the whole span including pauses (speech is 76.3% of the span).

  - 25 pauses ≥150 ms, average 1184 ms, median 800 ms.

  - Faster phrases (≥+15%): P01, P09, P12, P14, P18, P19, P20, P26, P28, P29, P31, P32, P33, P44, P45, P46, P57, P59. Slower phrases (≤−15%): P02, P03, P07, P11, P16, P30, P34, P35, P36, P40, P41, P42, P48, P50, P52, P53, P54.

\- \*\*Analysis type:\*\* full audio analysis (forced alignment + vocals-stem VAD + fused pitch), not captions-only. YouTube captions: 329/330 caption words matched; median |offset| 0.08 s, p90 0.14 s. The 7 offsets \>1 s are all words followed by a long pause or breath, where the caption timing lags.

  

\#\# SSML

  

Placeholders mark where the rest of each line goes. The markup around them uses the measured values.

  

\`\`\`xml

\<speak\>

  \<\!-- P01 0.90-3.40s --\> \<prosody rate="+40%" pitch="-15%"\>It is literally impossible to \[phrase 1: rest of line\]\</prosody\> \<break time="400ms"/\>\<\!-- breath 500 ms --\>\<break time="1200ms"/\>

  \<\!-- P02 5.50-7.70s --\> \<prosody rate="-30%" pitch="+17%"\>You are so \<break time="200ms"/\> beautiful,\</prosody\> \<break time="200ms"/\>

  \<\!-- P03 7.90-9.04s --\> \<prosody rate="-40%" pitch="+30%"\>and so \<emphasis level="moderate"\>smart,\</emphasis\>\</prosody\>

  \<\!-- P04 9.16-12.08s --\> \<prosody pitch="-18%"\>and it kills me that \[phrase 4: rest of line\]\</prosody\> \<break time="600ms"/\>

  \<\!-- P05 12.80-13.20s --\> Like, \<break time="800ms"/\>

  \<\!-- P06 14.00-16.70s --\> \<prosody pitch="-7%"\>we have to always be \[phrase 6: rest of line\]\</prosody\> \<break time="1300ms"/\>

  \<\!-- P07 18.00-21.70s --\> \<prosody rate="-25%" pitch="+6%"\>but somehow we're \<break time="500ms"/\> \<emphasis level="moderate"\>always\</emphasis\> \<emphasis level="strong"\>doing\</emphasis\> \[phrase 7: rest of line\]\</prosody\> \<break time="1700ms"/\>\<\!-- breath 500 ms --\>\<break time="400ms"/\>

  \<\!-- P08 24.70-26.46s --\> \<prosody pitch="-7%"\>You have to be thin, \[phrase 8: rest of line\]\</prosody\>

  \<\!-- P09 26.64-28.46s --\> \<prosody rate="+30%" pitch="-11%"\>And you can never \<emphasis level="moderate"\>say\</emphasis\> \[phrase 9: rest of line\]\</prosody\>

  \<\!-- P10 28.68-30.84s --\> \<prosody pitch="-8%"\>You have to say you \[phrase 10: rest of line\]\</prosody\>

  \<\!-- P11 31.16-33.90s --\> \<prosody rate="-25%" pitch="-6%"\>but also you have to \[phrase 11: rest of line\] \<break time="200ms"/\>\</prosody\> \<break time="600ms"/\>

  \<\!-- P12 34.55-35.63s --\> \<prosody rate="+15%" pitch="-12%"\>You have to have money,\</prosody\>

  \<\!-- P13 35.83-38.80s --\> but you can't ask for \[phrase 13: rest of line\] \<break time="1500ms"/\>\<\!-- breath 300 ms --\>\<break time="500ms"/\>

  \<\!-- P14 41.11-41.83s --\> \<prosody rate="+50%" pitch="-17%"\>You have to be a \[phrase 14: rest of line\]\</prosody\>

  \<\!-- P15 41.97-42.87s --\> but you can't be \<emphasis level="moderate"\>mean.\</emphasis\>

  \<\!-- P16 43.13-44.11s --\> \<prosody rate="-25%"\>You have to \<emphasis level="strong"\>lead,\</emphasis\>\</prosody\>

  \<\!-- P17 44.35-46.27s --\> \<prosody pitch="+6%"\>but you \<emphasis level="moderate"\>can't\</emphasis\> \<emphasis level="strong"\>squash\</emphasis\> other \[phrase 17: rest of line\]\</prosody\>

  \<\!-- P18 46.31-47.95s --\> \<prosody rate="+25%" pitch="-14%"\>You're supposed to \<emphasis level="moderate"\>love\</emphasis\> being \[phrase 18: rest of line\]\</prosody\>

  \<\!-- P19 48.03-50.00s --\> \<prosody rate="+30%" pitch="-10%"\>but don't talk about your \[phrase 19: rest of line\]\</prosody\> \<break time="200ms"/\>

  \<\!-- P20 50.27-51.65s --\> \<prosody rate="+30%" pitch="+20%"\>You have to be a \[phrase 20: rest of line\]\</prosody\>

  \<\!-- P21 51.99-54.80s --\> \<prosody pitch="-18%"\>but also always be looking \[phrase 21: rest of line\]\</prosody\> \<break time="300ms"/\>

  \<\!-- P22 55.37-57.51s --\> \<prosody pitch="+9%"\>You have to answer for \[phrase 22: rest of line\]\</prosody\>

  \<\!-- P23 57.55-58.37s --\> which is insane,

  \<\!-- P24 58.63-59.63s --\> but if you \<emphasis level="moderate"\>point\</emphasis\> that \[phrase 24: rest of line\]

  \<\!-- P25 59.95-61.47s --\> \<prosody pitch="+7%"\>you're accused of complaining.\</prosody\>

  \<\!-- P26 61.63-63.07s --\> \<prosody rate="+45%" pitch="-7%"\>You're supposed to stay pretty \[phrase 26: rest of line\]\</prosody\>

  \<\!-- P27 63.11-65.55s --\> \<prosody pitch="-9%"\>but not so pretty that \[phrase 27: rest of line\]\</prosody\>

  \<\!-- P28 65.57-66.77s --\> \<prosody rate="+50%"\>or that you threaten other \[phrase 28: rest of line\]\</prosody\>

  \<\!-- P29 66.83-68.83s --\> \<prosody rate="+50%"\>because you're supposed to be \[phrase 29: rest of line\]\</prosody\>

  \<\!-- P30 68.89-72.80s --\> \<prosody rate="-25%" pitch="+7%"\>But always \<emphasis level="moderate"\>stand\</emphasis\> out and \[phrase 30: rest of line\]\</prosody\> \<break time="400ms"/\>

  \<\!-- P31 73.23-75.07s --\> \<prosody rate="+35%"\>But never \<emphasis level="moderate"\>forget\</emphasis\> that the \[phrase 31: rest of line\]\</prosody\>

  \<\!-- P32 75.13-76.55s --\> \<prosody rate="+45%" pitch="+8%"\>So \<emphasis level="moderate"\>find\</emphasis\> a way to \[phrase 32: rest of line\]\</prosody\>

  \<\!-- P33 76.57-78.29s --\> \<prosody rate="+15%"\>but \<emphasis level="moderate"\>also\</emphasis\> always be grateful.\</prosody\> \<break time="200ms"/\>

  \<\!-- P34 78.60-80.60s --\> \<prosody rate="-15%" pitch="-10%"\>You have to never get \[phrase 34: rest of line\]\</prosody\>

  \<\!-- P35 80.75-82.11s --\> \<prosody rate="-40%"\>never be rude,\</prosody\>

  \<\!-- P36 82.33-83.49s --\> \<prosody rate="-30%" pitch="-14%"\>never show off,\</prosody\>

  \<\!-- P37 83.73-84.91s --\> \<prosody pitch="+17%"\>never be \<emphasis level="moderate"\>selfish,\</emphasis\>\</prosody\>

  \<\!-- P38 85.03-85.91s --\> never fall \<emphasis level="strong"\>down,\</emphasis\>

  \<\!-- P39 85.95-86.53s --\> \<prosody pitch="+10%"\>never \<emphasis level="moderate"\>fail,\</emphasis\>\</prosody\>

  \<\!-- P40 86.59-87.41s --\> \<prosody rate="-20%" pitch="+11%"\>never show \<emphasis level="strong"\>fear,\</emphasis\>\</prosody\>

  \<\!-- P41 88.05-89.75s --\> \<prosody rate="-30%"\>\<emphasis level="moderate"\>never\</emphasis\> get \<emphasis level="moderate"\>out\</emphasis\> of \<emphasis level="moderate"\>line.\</emphasis\>\</prosody\>

  \<\!-- P42 89.89-90.91s --\> \<prosody rate="-35%" pitch="+19%"\>It's \<emphasis level="strong"\>too\</emphasis\> \<emphasis level="moderate"\>hard\!\</emphasis\>\</prosody\>

  \<\!-- P43 90.99-92.42s --\> \<prosody pitch="-16%"\>It's too contradictory\</prosody\>

  \<\!-- P44 92.52-95.16s --\> \<prosody rate="+20%"\>and \<emphasis level="moderate"\>nobody\</emphasis\> \<emphasis level="moderate"\>gives\</emphasis\> you a \[phrase 44: rest of line\]\</prosody\>

  \<\!-- P45 95.33-96.39s --\> \<prosody rate="+20%" pitch="+22%"\>And it \<emphasis level="strong"\>turns\</emphasis\> \<emphasis level="moderate"\>out\</emphasis\> in \[phrase 45: rest of line\]\</prosody\>

  \<\!-- P46 96.42-98.19s --\> \<prosody rate="+50%"\>that not only are you \[phrase 46: rest of line\]\</prosody\>

  \<\!-- P47 98.23-100.80s --\> \<prosody pitch="+8%"\>but also everything is your \[phrase 47: rest of line\]\</prosody\> \<break time="1900ms"/\>\<\!-- breath 400 ms --\>\<break time="2800ms"/\>

  \<\!-- P48 105.90-107.20s --\> \<prosody rate="-25%" pitch="+19%"\>\<emphasis level="moderate"\>I'm\</emphasis\> just so \<emphasis level="strong"\>tired\</emphasis\>\</prosody\> \<break time="800ms"/\>

  \<\!-- P49 108.00-110.40s --\> of \<emphasis level="moderate"\>watching\</emphasis\> myself and every \<break time="700ms"/\>

  \<\!-- P50 111.10-113.40s --\> \<prosody rate="-35%"\>\<emphasis level="moderate"\>single\</emphasis\> other woman\</prosody\>

  \<\!-- P51 113.50-114.88s --\> \<prosody pitch="-12%"\>\<emphasis level="moderate"\>tie\</emphasis\> herself into knots\</prosody\>

  \<\!-- P52 115.18-117.28s --\> \<prosody rate="-35%" pitch="-15%"\>so that people will like \[phrase 52: rest of line\]\</prosody\> \<break time="3700ms"/\>

  \<\!-- P53 121.20-122.90s --\> \<prosody rate="-30%" pitch="+7%"\>And if all of that\</prosody\> \<break time="1200ms"/\>

  \<\!-- P54 124.10-125.80s --\> \<prosody rate="-15%" pitch="+20%"\>is also \<emphasis level="moderate"\>true\</emphasis\> for a\</prosody\> \<break time="300ms"/\>

  \<\!-- P55 126.10-126.70s --\> doll \<break time="1600ms"/\>

  \<\!-- P56 128.30-128.70s --\> just \<break time="1600ms"/\>

  \<\!-- P57 130.30-131.70s --\> \<prosody rate="+20%" pitch="-10%"\>representing a woman,\</prosody\> \<break time="3000ms"/\>

  \<\!-- P58 134.70-135.20s --\> \<prosody pitch="+14%"\>then\</prosody\> \<break time="800ms"/\>

  \<\!-- P59 136.00-137.00s --\> \<prosody rate="+20%" pitch="+14%"\>I \<emphasis level="moderate"\>don't\</emphasis\> \<emphasis level="moderate"\>even\</emphasis\> know.\</prosody\>

\</speak\>

\`\`\`

  

### **Slot 3 — Andor S1E10 (measured SSML)**

\# Luthen Rael (Stellan Skarsgård), "sacrifice" monologue, Andor S1E10 "One Way Out" — SSML timing & tonality

  

\#\# Source and analysis summary

  

\- \*\*Source video:\*\* \[Andor | Luthen Rael’s Monologue | Disney+\](https://www.youtube.com/watch?v=-3RCme2zZRY) — channel: Star Wars (official, verified); length 1:28; 3,943,808 views

\- \*\*Clip offsets (from this video's start):\*\* speech starts 0:11.700 (11700 ms), ends 1:27.200 (87200 ms)

\- \*\*Average pause length (≥150 ms):\*\* 1420 ms (median 1200 ms, 20 pauses)

\- \*\*Longest pauses:\*\* 3600 ms after P02; 2900 ms after P05; 2500 ms after P04; 2500 ms after P30; 2300 ms after P07

\- \*\*Pitch:\*\* median F0 131.9 Hz; typical range (p10–p90) 101.8–163.9 Hz (8.24 st); extremes 90.7–188.0 Hz

\- \*\*Pacing:\*\*

  - Articulation rate 4.84 syll/s while speaking; 3.02 syll/s over the whole span including pauses (speech is 62.4% of the span).

  - 20 pauses ≥150 ms, average 1420 ms, median 1200 ms.

  - Faster phrases (≥+15%): P09, P15, P16, P17, P18, P22. Slower phrases (≤−15%): P07, P08, P14, P20, P24, P27, P28, P29.

\- \*\*Analysis type:\*\* full audio analysis (forced alignment + vocals-stem VAD + fused pitch), not captions-only. No captions for this upload. Compared with faster-whisper and stable-ts word timestamps: median |offset| 0.05 s. The larger offsets come from repeated short words ("I", "my") being matched to the wrong occurrence.

  

\#\# SSML

  

Placeholders mark where the rest of each line goes. The markup around them uses the measured values.

  

\`\`\`xml

\<speak\>

  \<\!-- P01 1.20-2.80s --\> \<\!-- other speaker (Lonni), not Luthen: And what do you sacrifice? --\> \<break time="8900ms"/\> \<\!-- gap after Lonni's question, before Luthen starts --\>

  \<\!-- P02 11.70-12.30s --\> \<prosody pitch="-15%"\>Calm.\</prosody\> \<break time="3600ms"/\>

  \<\!-- P03 15.90-16.50s --\> \<prosody pitch="+9%"\>Kindness.\</prosody\>

  \<\!-- P04 16.60-17.18s --\> Kinship. \<break time="2500ms"/\>

  \<\!-- P05 19.80-20.40s --\> \<prosody pitch="+17%"\>\<emphasis level="moderate"\>Love.\</emphasis\>\</prosody\> \<break time="2900ms"/\>

  \<\!-- P06 23.38-25.30s --\> I've given up all chance \[phrase 6: rest of line\]

  \<\!-- P07 25.34-27.20s --\> \<prosody rate="-15%" pitch="-19%"\>I've made my mind a \[phrase 7: rest of line\]\</prosody\> \<break time="2300ms"/\>

  \<\!-- P08 29.60-31.80s --\> \<prosody rate="-45%" pitch="+14%"\>I \<emphasis level="moderate"\>share\</emphasis\> my \<emphasis level="moderate"\>dreams\</emphasis\> with \[phrase 8: rest of line\]\</prosody\> \<break time="2000ms"/\>

  \<\!-- P09 33.80-38.50s --\> \<prosody rate="+30%" pitch="-14%"\>I \<emphasis level="strong"\>wake\</emphasis\> up every day \[phrase 9: rest of line\]\</prosody\> \<break time="900ms"/\>

  \<\!-- P10 39.40-40.80s --\> I'm damned for what I \[phrase 10: rest of line\] \<break time="1500ms"/\>

  \<\!-- P11 42.33-42.91s --\> \<prosody pitch="-13%"\>My anger,\</prosody\>

  \<\!-- P12 42.97-43.45s --\> \<prosody pitch="-12%"\>my ego,\</prosody\>

  \<\!-- P13 43.65-45.01s --\> \<prosody pitch="-13%"\>my unwillingness to yield,\</prosody\>

  \<\!-- P14 45.49-46.57s --\> \<prosody rate="-20%" pitch="+9%"\>my eagerness to fight,\</prosody\> \<break time="500ms"/\>

  \<\!-- P15 47.30-49.50s --\> \<prosody rate="+20%" pitch="+14%"\>they've set me on a \[phrase 15: rest of line\]\</prosody\> \<break time="1000ms"/\>

  \<\!-- P16 50.55-53.63s --\> \<prosody rate="+30%"\>I yearned to be a \[phrase 16: rest of line\]\</prosody\>

  \<\!-- P17 53.67-54.65s --\> \<prosody rate="+25%" pitch="+13%"\>and by the \<emphasis level="moderate"\>time\</emphasis\> I \[phrase 17: rest of line\]\</prosody\> \<break time="1200ms"/\>

  \<\!-- P18 56.00-57.69s --\> \<prosody rate="+45%" pitch="-13%"\>there was no longer any \[phrase 18: rest of line\]\</prosody\>

  \<\!-- P19 57.73-58.15s --\> \<prosody pitch="+15%"\>What is my,\</prosody\>

  \<\!-- P20 58.47-59.73s --\> \<prosody rate="-15%"\>what is my sacrifice?\</prosody\> \<break time="1600ms"/\>

  \<\!-- P21 61.40-63.90s --\> I'm \<emphasis level="moderate"\>condemned\</emphasis\> to use the \[phrase 21: rest of line\] \<break time="1000ms"/\>

  \<\!-- P22 64.90-65.60s --\> \<prosody rate="+20%" pitch="-15%"\>to defeat them.\</prosody\> \<break time="400ms"/\>

  \<\!-- P23 66.00-68.40s --\> \<prosody pitch="+11%"\>I \<emphasis level="strong"\>burn\</emphasis\> my decency for \[phrase 23: rest of line\]\</prosody\> \<break time="300ms"/\>

  \<\!-- P24 68.70-69.70s --\> \<prosody rate="-15%"\>I burn my life\</prosody\> \<break time="600ms"/\>

  \<\!-- P25 70.30-72.50s --\> \<prosody pitch="+14%"\>to \<emphasis level="moderate"\>make\</emphasis\> a sunrise that \[phrase 25: rest of line\]\</prosody\> \<break time="1200ms"/\>

  \<\!-- P26 73.70-76.30s --\> And the \<emphasis level="moderate"\>ego\</emphasis\> that started \[phrase 26: rest of line\] \<break time="500ms"/\>

  \<\!-- P27 76.99-77.70s --\> \<prosody rate="-40%"\>mirror or\</prosody\>

  \<\!-- P28 77.90-78.93s --\> \<prosody rate="-30%" pitch="+17%"\>an \<emphasis level="moderate"\>audience\</emphasis\> or\</prosody\> \<break time="300ms"/\>

  \<\!-- P29 79.30-80.90s --\> \<prosody rate="-20%" pitch="+33%"\>the light of \<emphasis level="moderate"\>gratitude.\</emphasis\>\</prosody\> \<break time="1600ms"/\>

  \<\!-- P30 82.50-83.90s --\> So what do I \<emphasis level="moderate"\>sacrifice?\</emphasis\> \<break time="2500ms"/\>

  \<\!-- P31 86.40-87.20s --\> \<prosody pitch="+38%"\>\<emphasis level="moderate"\>Everything\!\</emphasis\>\</prosody\>

\</speak\>

\`\`\`

**Fixture file format**

  - Markdown file with front matter: title, source, scene, profile (Audio tags, Google), features exercised, transcript origin, date added.
  - Body is the transcript text, marked up in the profile.
  - Stored in a developer-only folder, outside the repo or git-ignored, and excluded from release builds.

**Fixture workflow**

1.  Developer pastes the transcript.
2.  Run the AI delivery-marks pass (section 8) with the output style set to Audio tags (Google).
3.  Review the diff, adjust marks, save as the fixture.
4.  Round-trip check: stripping the markup returns the pasted transcript exactly.
