## Why

Highlights are found on every scan, but they have no identity of their own: rename a note or move a highlight and nothing links the highlight to what was built from it. Word notes (#35) need to point at the exact paragraph a word was read in, and Radica needs to know which notes it has already seen. Issue: #32. It builds on #20, which only reads.

## What Changes

- Radica processes a source on its own after a scan, without the user asking: it adds `radica_id` and `radica_processed` (a full timestamp) to the frontmatter and a block id (`^abc123`) at the end of each plain paragraph that has a highlight. Nothing else in the note changes.
- A note is processed only after it has been unchanged for a few minutes, so it is never written while it is being edited in Obsidian. Highlights still appear at once, since finding them only reads.
- Highlights added later are picked up: a highlighted plain paragraph without a block id gets one on the next scan. Existing ids are kept.
- A highlight gets a stable identity from its note's `radica_id`, its paragraph's block id, its text and which occurrence of that text it is in the paragraph.
- Two notes with the same `radica_id` (a copied note) are detected, and the later one gets a new id.
- A processed highlight opens its note in Obsidian at its paragraph, where Obsidian allows it, and otherwise opens the note.
- The scan no longer promises never to write: it writes only to process notes, as above.

Not included: block ids for highlights in lists, quotes, tables and headings (#57; they are found and listed but get no id), in-app marking, word notes and cards (#34, #35), and a faster scan that skips unchanged notes (#56). Notes outside `sources` are never touched.

## Capabilities

### New Capabilities
- `source-processing`: processing a source on its own, identifying its highlights, and opening one at its paragraph.

### Modified Capabilities
- `highlight-extraction`: the requirement that scanning never changes a note now allows processing as the only exception.

## Impact

- `Radica/Radica/Highlights/`: the parser reports a paragraph's existing block id and strips it from the readable text; a processing step edits a note's text; the scan calls it; highlights gain an identity; the source screens show processed state and open at the paragraph.
- `Radica/Radica/Vault/`: reuses the coordinated, compare-before-save writing; adds saving a note's whole text through it for processing.
- `Radica/RadicaTests/`: tests for processing, identity, quiet period and duplicate ids.
- `README.md`: says that Radica writes `radica_id`, `radica_processed` and block ids into sources.
- No new dependencies and no project file changes.
