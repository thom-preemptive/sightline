# **Sightline Markup Specification v0.3 (draft)**

**Version: 0.3,** 2026-12-05. Status: draft. Only the cue delimiter, the status of square brackets and the rise and fall glyphs are decided; the rest is open and listed in section 6.

This is the specification for Sightline markup, the native way to mark delivery directions in a script. The product requirements are in `Sightline-Requirements-v0.74.md` (or its current version) and the decision record is `DECISIONS.md` (D49). Tracking issue: #74.

Changes go through pull requests, like the rest of `docs/`. See `CONTRIBUTING.md` and `CLA.md`.

## **1. Purpose**

A script is plain Markdown. Sightline markup adds delivery directions on top of it: how to say the next word, not just which word. Writers can author in it directly, so it is a public format, not an internal detail. Other dialects (broadcast conventions, SSML, vendor audio tags) are read through profiles and translated to the same internal cues.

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

An informal review on 2026-12-05 checked each candidate against Markdown readers and other widely used syntaxes. It is not exhaustive. Community input is welcome (section 6).

| Candidate | Outcome | Reason |
| --- | --- | --- |
| `[ ]` | Not the native form | Markdown links and references; vendor audio tags use it |
| `< >` | Not the native form | HTML and SSML; Markdown passes tags through |
| `*` opener | Set aside | Markdown emphasis |
| `{#` | Set aside | Pandoc attributes; Jinja comments |
| `~~ ~~` | Set aside | GitHub-flavored Markdown strikethrough |
| `(( ))` | Set aside | Roam and Obsidian block references |
| `\|\| \|\|` | Set aside | Discord spoilers; Markdown table separator |
| `{:` | Set aside | kramdown attribute lists (a Markdown reader) |
| `{\|` | Set aside | MediaWiki tables |
| `\|:` | Set aside | Markdown table alignment row |
| `{!` | Set aside | No known conflict, but reads as emphasis to writers |
| **`{@ @}`** | **Chosen** | Markdown readers ignore it. Known overlap: inline tags such as `{@link}` in Javadoc-style code comments, which a teleprompter script does not live in. The mirrored closer `@}` avoids the Javadoc shape. |

## **5. Relationship to other dialects**

- Profiles (Broadcast conventions, SSML, Audio tags for ElevenLabs and Google) read their own syntax and translate it to the same internal cues. The Google audio-tags profile reads both square-bracket and angle-bracket tags (D48).
- Square brackets are cues only when the active profile reads them (D50). In a native Sightline-markup file, `[warm]` is plain text. The bracket profiles translate their brackets into `{@ @}` cues on import.
- HTML-comment stage directions remain a supported authoring form (D46).

## **5A. Marks and reserved glyphs**

**Defined (D53).** Rise is ↗ (U+2197) and fall is ↘ (U+2198), the diagonal arrows the IPA uses for global rise and fall. They are drawn as text, not emoji (text-style variation selector U+FE0E). How a writer types them is open (section 6).

**Reserved.** These glyphs are reserved for future use and must not be given any other meaning by a parser, profile or tool:

| Glyph | Reserved for |
| --- | --- |
| ↑ (U+2191) | A marked upward pitch jump on one word (post-v1) |
| ↓ (U+2193) | A marked downward pitch jump on one word (post-v1) |

The straight arrows mark a jump at a single word, as in conversation-analysis transcripts. The diagonal arrows mark the movement of a phrase.

## **6. Open items**

- [ ] Inner grammar: cue names and vocabulary (#14), close markers, pauses and tone or stress marks (#16), multi-sentence scope (#24).
- [ ] How a writer types rise and fall (the glyphs themselves are defined in section 5A).
- [ ] Glyphs for stress and long pause (#16).
- [ ] Escape syntax, including how to write a literal `{@` or `@}` (#36).
- [x] Bare square brackets in a Sightline-markup file: plain text; cues only through a bracket profile (D50).
- [ ] Final name of the format (working name: Sightline markup).
- [ ] How the markup version is declared (for example in front matter) and the compatibility promise.
- [ ] Worked example script.
- [ ] Wider conflict review with community input.

## **Revision history**

| Version | Date | Change |
| --- | --- | --- |
| 0.3 | 2026-12-05 | Rise and fall glyphs defined (D53). Straight arrows ↑ and ↓ listed as reserved (section 5A). |
| 0.2 | 2026-12-05 | Square brackets are plain text in native files; cues only through a bracket profile (D50). |
| 0.1 | 2026-12-05 | Draft started. Cue delimiter `{@ @}` decided (D49). |
