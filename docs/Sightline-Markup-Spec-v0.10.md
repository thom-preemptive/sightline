# **Sightline Markup Specification v0.10 (draft)**

**Version: 0.10,** 2026-12-05. Status: draft. Only the cue delimiter, the status of square brackets, the rise and fall glyphs, how they are typed, which word they apply to and that the arrows are display only are decided; the rest is open and listed in section 6. Sources are cited as [R1] to [R25] and listed in Appendix B.

This is the specification for Sightline markup, the native way to mark delivery directions in a script. The product requirements are in the latest `Sightline-Requirements-v*.md` in this folder and the decision record is `DECISIONS.md` (D49). Tracking issue: #74.

Changes go through pull requests, like the rest of `docs/`. See `CONTRIBUTING.md` and `CLA.md`.

## **1. Purpose**

A script is plain Markdown. Sightline markup adds delivery directions on top of it: how to say the next word, not just which word. Writers can author in it directly, so it is a public format, not an internal detail. Other dialects (broadcast conventions, SSML [R6], vendor audio tags [R1] [R2] [R5]) are read through profiles and translated to the same internal cues.

## **2. Design goals**

- **Invisible to Markdown.** A Markdown reader passes a cue through without reformatting the text around it.
- **Typeable.** A writer can enter a cue by hand without special tools.
- **Unambiguous.** One opener, one closer, no overlap with ordinary spoken prose.
- **Vendor-neutral.** Sightline defines its own syntax and does not borrow any vendor's.
- **Stable.** A script written today keeps loading. See open item on versioning (section 6).

## **3. Cue delimiter (decided, D49)**

A cue opens with `{@` and closes with `@}`.

```
{@warm@} Thank you all for coming tonight.
```

The inner content is not yet specified (section 6). Examples elsewhere use the cue names of the draft core list in the requirements (section 3) and are illustrative.

## **4. How the delimiter was chosen**

A review on 2026-12-05 checked each candidate against Markdown readers and other widely used syntaxes, using the documentation cited in Appendix B. It is not exhaustive. Community input is welcome (section 6).

| Candidate | Outcome | Reason |
| --- | --- | --- |
| `[ ]` | Not the native form | Markdown links and references [R21]; ElevenLabs and Google 3.1 audio tags use it [R1] [R5] |
| `< >` | Not the native form | SSML [R6] and Gemini 3.8 tags [R2]; Markdown passes HTML tags through [R21] |
| `*` opener | Set aside | Markdown emphasis |
| `{#` | Set aside | Pandoc attributes [R12]; Jinja comments [R13] |
| `~~ ~~` | Set aside | GitHub-flavored Markdown strikethrough [R16] |
| `(( ))` | Set aside | Roam block references [R18]. Obsidian does not use this form [R19]. |
| `\|\| \|\|` | Set aside | Discord spoilers [R17]; Markdown table separator [R16] |
| `{:` | Set aside | kramdown attribute lists (a Markdown reader) [R11] |
| `{\|` | Set aside | MediaWiki tables [R20, not verified] |
| `\|:` | Set aside | Markdown table alignment row [R16] |
| `{!` | Set aside | No known conflict, but reads as emphasis to writers |
| **`{@ @}`** | **Chosen** | Markdown readers ignore it. Known overlap: inline tags such as `{@link}` in Javadoc [R14] and JSDoc [R15] code comments, which a teleprompter script does not live in. The mirrored closer `@}` avoids the Javadoc shape. |

## **5. Relationship to other dialects**

- Profiles (Broadcast conventions, SSML, Audio tags for ElevenLabs and Google) read their own syntax and translate it to the same internal cues. The Google audio-tags profile reads both square-bracket tags (Gemini 3.1 and 2.5 [R1] [R3]) and angle-bracket tags (Gemini 3.8 [R2] [R4]) (D48).
- Square brackets are cues only when the active profile reads them (D50). In a native Sightline-markup file, `[warm]` is plain text. The bracket profiles translate their brackets into `{@ @}` cues on import.
- HTML-comment stage directions remain a supported authoring form (D46).

## **5A. Marks and reserved glyphs**

**Defined (D53).** Rise is ↗ (U+2197) and fall is ↘ (U+2198), the diagonal arrows the IPA uses for global rise and fall [R7]. They are drawn as text, not emoji (text-style variation selector U+FE0E). A writer types them as cues: `{@rise@}` and `{@fall@}` (D56). The arrows are how they display. A mark applies to the word that follows it (D57), as the IPA places its arrows before the syllable they describe [R7]: in `The deal closes {@fall@} tomorrow.` the fall is on "tomorrow". The arrows are display only: a writer does not type them, and the parser does not read them as marks (D58).

**Stress (D54).** Stress is written as Markdown bold or ALL CAPS (with the acronym guards in the requirements). Underline is not a stress form, because standard Markdown has no underline syntax [R21, not verified]. Italics is reserved (D55, below). There is one stress mark for now; levels are reserved below.

**Reserved.** These glyphs are reserved for future use and must not be given any other meaning by a parser, profile or tool:

| Glyph | Reserved for |
| --- | --- |
| ↑ (U+2191) | A marked upward pitch jump on one word (post-v1) |
| ↓ (U+2193) | A marked downward pitch jump on one word (post-v1) |
| Italics (`*text*`, `_text_`) | One of the distinct forms of emphasis described under "Forms of emphasis" below (to be defined). Until then it carries no delivery meaning; the text is shown in italics as written (D55). |
| Stress levels | Degrees of stress, for example caps versus bold caps, or more underlines for more stress as in [R10] (future expansion). Until then, every stress form means one level. |

The straight arrows mark a jump at a single word, as in conversation-analysis transcripts [R8]. The diagonal arrows mark the movement of a phrase.

**Forms of emphasis (why italics is reserved).** Emphasis is not one thing. Public-speaking and voice-coaching texts describe it as built from pitch, loudness, pauses and pace [R22] [R23]. Linguistics separates default phrasal or nuclear stress, usually on the last stressed word of a phrase, from contrastive or emphatic stress, which changes the meaning: "I didn't take the test yesterday" means something different with each word stressed [R24]. Studies of prosodic focus find that focus is realized through several phonetic cues at once, with pitch the strongest, duration a moderate cue and intensity mainly marking the accent [R25]. In print, stress is usually shown in italics [R24]. Sightline therefore holds italics back for one of these forms rather than treating it as another spelling of plain stress. Which form it carries is open (section 6). Until it is defined, other effects are written with cues, pauses and the rise and fall arrows (D54).

There is no rich-text import on the roadmap, so formats that can carry underline (word-processor paste, HTML) are out of scope for now (D55).

## **6. Open items**

- [ ] Inner grammar: cue names and vocabulary (#14), close markers, pauses and tone or stress marks (#16), multi-sentence scope (#24).
- [x] ↗ and ↘ are display only, not typed input (D58).
- [ ] Glyphs for stress and long pause (#16).
- [ ] Which form of emphasis italics carries (reserved, D55; see "Forms of emphasis" in section 5A).
- [ ] Escape syntax, including how to write a literal `{@` or `@}` (#36).
- [x] Bare square brackets in a Sightline-markup file: plain text; cues only through a bracket profile (D50).
- [ ] Final name of the format (working name: Sightline markup).
- [ ] How the markup version is declared (for example in front matter) and the compatibility promise.
- [ ] Worked example script.
- [ ] Wider conflict review with community input.
- [ ] Verify the MediaWiki entry [R20] and the CommonMark entry [R21], which could not be read when the references were gathered.

## **Appendix A. Reference notations**

How the established notations map to Sightline. "Adopted" means Sightline uses it; "Reserved" means held for later; "Not adopted" means not used so far.

| Concept | Established notation | Source | Sightline |
| --- | --- | --- | --- |
| Rise or fall of a phrase | ↗ global rise, ↘ global fall | IPA [R7] | Adopted (D53); typed as `{@rise@}` and `{@fall@}` (D56); applies to the following word (D57) |
| Marked pitch jump on a word | ↑ and ↓ | Jefferson [R8] | Reserved (section 5A) |
| Inflection on a word | Upward or downward angled arrow over the word | Voice-over practice [R10] | Same idea as ↗ and ↘ |
| Stress | Underline or bold; more underlines for more stress | NPR [R9], Drew [R10], Jefferson [R8] | Bold and ALL CAPS, one level; underline is not a stress form (D54); levels reserved (section 5A) |
| Louder | Upper case | Jefferson [R8] | Not adopted (caps mean stress) |
| Brief pause or breath | `/` | NPR [R9], Drew [R10] | Adopted (`/`) |
| Longer pause | Larger or repeated slashes; timed pause such as `(1.4)` | Drew [R10], Jefferson [R8] | Adopted (`//`) |
| Speed up, slow down | `>` and `<` | NPR [R9], Jefferson [R8] | Not adopted; pace is a cue for now |
| Tone or attitude | Parenthetical notes; emoji; a letter in a circle | NPR [R9], Drew [R10] | Parentheses count as a cue only when the content matches the cue vocabulary (D45) |
| Intonation labels | ToBI tones H and L, boundary tones H% and L% | [R7] | Not adopted |
| Emphatic or contrastive stress | Stress on a different word changes the meaning; shown in italics in print | Linguistics [R24] | Italics reserved (D55) |
| Ways to build emphasis | Pitch, loudness, pauses, pace; duration | Public speaking [R22] [R23], prosody research [R25] | Cues, pauses, arrows (D54) |
| Vendor expressive tags, square brackets | `[short pause]`, `[laughs]`, `[whispers]` | Google [R1] [R3], ElevenLabs [R5] | Read by profiles (D50) |
| Vendor expressive tags, angle brackets | `<short pause>`, `<sigh>` | Google Gemini 3.8 [R2] [R4] | Read by the Google profile (D48) |
| Speech markup | `<break>`, `<prosody>`, `<sub>` | SSML [R6] | Read by the SSML profile |

## **Appendix B. References**

Verification: "Read" means the page was retrieved and the cited claim checked on 2026-12-05. Several pages came from a stored copy, so the date shown is the copy's, where known. Third-party pages are marked.

| ID | Source | Used for | Verification |
| --- | --- | --- | --- |
| R1 | Google Cloud, Gemini-TTS. https://docs.cloud.google.com/text-to-speech/docs/gemini-tts | Square-bracket tags such as `[sigh]`, `[laughs]`, `[short pause]` | Read; stored copy 2026-12-05 |
| R2 | Google, Text-to-speech generation (TTS), Gemini API docs. https://ai.google.dev/gemini-api/docs/speech-generation | Angle-bracket tags for Gemini 3.8 | Read; page dated 2026-10-28; stored copy 2026-11-02 |
| R3 | Google Cloud blog, Gemini 3.1 Flash TTS on Google Cloud, 2026-04-15. https://cloud.google.com/blog/products/ai-machine-learning/gemini-3-1-flash-tts-on-google-cloud/ | "All inline tags must be enclosed in square brackets" | Read; stored copy |
| R4 | Runware, Gemini 3.8 Flash TTS inline tags guide (third party). https://runware.ai/docs/models/google-gemini-3-8-flash-tts/guides/inline-tags | Square brackets reserved for speaker labels in 3.8 | Read; stored copy 2026-12-05; third party |
| R5 | ElevenLabs, How do audio tags work with Eleven v3 and v4? https://elevenlabs.io/docs/help-center/product/core-capabilities/text-to-speech/how-do-audio-tags-work-with-eleven-v3-and-v4 | Square-bracket audio tags | Read; stored copy 2026-12-05 |
| R6 | W3C, Speech Synthesis Markup Language (SSML) Version 1.1, Recommendation, 2010-09-07. https://www.w3.org/TR/speech-synthesis11/ | SSML elements | Read |
| R7 | Wikipedia, Intonation (linguistics). https://en.wikipedia.org/wiki/Intonation_(linguistics) | IPA global rise and fall arrows; ToBI; Trager-Smith | Read; stored copy 2026-11-16 |
| R8 | Jefferson Transcription Symbols. https://universitytranscriptions.co.uk/wp-content/uploads/Jefferson-Transcription-Symbols.pdf | Pitch arrows, stress, pauses, volume and speed marks | Read |
| R9 | NPR Training, How marking scripts can help you sound more natural, 2025-09-29. https://www.npr.org/sections/npr-training/2025/09/29/g-s1-90460/how-marking-scripts-can-help-you-sound-more-natural | Slash, underline or bold, `>` and `<`, tone cues | Read; stored copy |
| R10 | Peter Drew, Take Your Copy to the Woodshed. https://www.peterdrewvo.com/voice-over-articles/take-your-copy-to-the-woodshed | Arrows, underscores, slashes, attitude marks (voice-over practice) | Read |
| R11 | kramdown, Syntax. https://kramdown.gettalong.org/syntax | `{:` attribute list opener | Read; stored copy 2026-12-05 |
| R12 | Pandoc, User's Guide. https://pandoc.org/MANUAL | `{#identifier .class}` heading attributes | Read; stored copy |
| R13 | Jinja, Template Designer Documentation. https://jinja.palletsprojects.com/templates/ | `{# #}` comments, `{{ }}` and `{% %}` | Read; stored copy |
| R14 | Oracle, JavaDoc Documentation Comment Specification for the Standard Doclet (JDK 24). https://docs.oracle.com/en/java/javase/24/docs/specs/javadoc/doc-comment-spec.html | Inline tags of the form `{@identifier content}` | Read |
| R15 | JSDoc, Block and inline tags. https://jsdoc.app/about-block-inline-tags | `{@link}` inline tags | Read |
| R16 | GitHub Flavored Markdown Spec, version 0.29-gfm (2019-04-06). https://github.github.com/gfm | `~` and `~~` strikethrough; pipe tables and colon alignment | Read; stored copy 2026-11-11 |
| R17 | Discord Support, Markdown Text 101. https://support.discord.com/hc/en-us/articles/360022320632 | `||spoiler||` | Read; stored copy |
| R18 | Roam Markdown Cheatsheet (third party). https://unpkg.com/roam-research-mcp@5.0.0/build/Roam_Markdown_Cheatsheet.md | `((block-uid))` block references | Read; stored copy 2026-11-29; third party |
| R19 | Obsidian Help, Internal links. https://obsidian.md/help/links | Block links use `[[Note#^id]]`, not `(( ))` | Read; stored copy 2026-12-05 |
| R20 | MediaWiki, Help:Tables. https://www.mediawiki.org/wiki/Help:Tables | `{|` and `|}` table markers | Not verified: the page could not be read |
| R22 | Misti Wills with Lumen Learning, Emphasis, Volume, and Pauses, Public Speaking, Module 8 (CC BY). https://courses.lumenlearning.com/wm-publicspeaking/chapter/emphasis-volume-and-pauses/ | Emphasis through pitch, loudness and pauses | Read |
| R23 | Jeremy Rose, Communication in Practice, section 14.5 Vocal Delivery (CC BY 4.0). https://open.lib.umn.edu/commpractice/chapter/vocal-delivery/ | Pitch, volume, rate and pauses as the means of emphasis | Read; stored copy |
| R24 | Wikipedia, Stress (linguistics). https://en.wikipedia.org/wiki/Stress_(linguistics) | Phrasal, nuclear and contrastive stress; acoustic cues; stress shown in italics in print | Read; stored copy 2026-10-26 |
| R25 | Roessig, Winter and Mücke, Tracing the Phonetic Space of Prosodic Focus Marking, 2022-05-19. https://www.ncbi.nlm.nih.gov/pmc/articles/PMC9160369/ | Focus realized through several phonetic cues: pitch, duration, intensity | Read; the journal name was not confirmed from the page text; stored copy |
| R21 | CommonMark. https://commonmark.org/ | Markdown links, references and raw HTML | Not verified: not retrieved |

## **Revision history**

| Version | Date | Change |
| --- | --- | --- |
| 0.10 | 2026-12-05 | The rise and fall arrows are display only; they are not typed or parsed as input (D58). |
| 0.9 | 2026-12-05 | A rise or fall mark applies to the word that follows it (D57). |
| 0.8 | 2026-12-05 | Rise and fall are typed as `{@rise@}` and `{@fall@}` (D56). |
| 0.7 | 2026-12-05 | Italics reserved for a future form of emphasis, with the research behind the different forms (section 5A, R22 to R25). Rich-text import noted as not on the roadmap (D55). |
| 0.6 | 2026-12-05 | Stress is bold or ALL CAPS; underline removed (D54). |
| 0.5 | 2026-12-05 | Reserved stress levels (caps versus bold caps) for future expansion. Removed the speed-mark reservation added in v0.4 by mistake. Italics listed as an open item. |
| 0.4 | 2026-12-05 | Reserved inline speed-up and slow-down marks for future expansion (section 5A). Added citations [R1] to [R21], Appendix A (reference notations) and Appendix B (references). Corrected the `(( ))` entry: Obsidian does not use double parentheses for block references; Roam does. |
| 0.3 | 2026-12-05 | Rise and fall glyphs defined (D53). Straight arrows ↑ and ↓ listed as reserved (section 5A). |
| 0.2 | 2026-12-05 | Square brackets are plain text in native files; cues only through a bracket profile (D50). |
| 0.1 | 2026-12-05 | Draft started. Cue delimiter `{@ @}` decided (D49). |
