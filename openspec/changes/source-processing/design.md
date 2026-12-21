## Context

Highlight extraction (#20) reads every note in `sources` on each scan and returns plain highlights; it never writes. Vault access already saves with a compare-before-save and keeps both versions when a note changed, handles CRLF notes, and sets a frontmatter property. A note's modification date is available from the file system. The clipper's other properties stay as they are, and `radica_id` and `radica_processed` are reserved for Radica (see the `source-capture` spec). Source notes rarely change after clipping and highlighting.

## Goals / Non-Goals

**Goals:**
- Processing as a pure function from a note's text to its processed text, tested without files or a device.
- Writing to a note only when there is something to write, and never while the note is being edited.

**Non-Goals:**
- Block ids in lists, quotes, tables and headings (#57).
- Skipping unchanged notes in the scan (#56): every scan still reads every note.
- Word notes (#35) and anything that refers to a highlight's identity.
- Keeping identities when a page is clipped again over an existing note.

## Decisions

- **Automatic, on scan, after a quiet period.** The user never opens or presses anything to process a source. A note is written only when it has not been modified for 3 minutes (its file modification date). Highlights are listed at once, since that only reads. Alternative: a Process button, rejected because the user does not want a chore.
- **What decides that a note needs processing is its text, not a date.** A note needs processing when it has highlights and no `radica_id`, or a highlight in a plain paragraph that does not end in a block id. `radica_processed` is a record for the reader and is never used to decide. Alternative: compare it with the modification date, rejected: the date is inside the file, so reading it means opening the note, and clocks on different devices disagree.
- **One edit, one save.** Processing computes the whole new text of the note (frontmatter properties and block ids together) and saves it once through the existing compare-before-save. If the note changed since it was read, nothing is written and a later scan tries again. Processing keeps the note's line endings.
- **Block ids are 6 characters (lowercase letters and digits), added at the end of the paragraph's last line after a space.** They avoid ids already in the note. A paragraph that already ends in a block id keeps it, whoever wrote it. The parser reports a paragraph's existing id and removes it from the readable sentence and paragraph.
- **Identity is the note's `radica_id`, the paragraph's block id, the highlight's text and its occurrence in the paragraph.** Occurrence is how many times that exact text is highlighted earlier in the same paragraph. Editing a highlight's text makes a new highlight; accepted. Alternative: block id and position, rejected because adding a highlight before another in a paragraph would shift identities.
- **`radica_id` is a UUID, `radica_processed` is an ISO 8601 date and time with the zone.**
- **Duplicate ids.** After reading the sources, notes that share a `radica_id` are grouped; the note with the earliest `radica_processed` keeps it, ties go to the path that sorts first, and the others get a new id through the same save. Alternative: ignore, rejected because two notes would share every highlight identity.
- **Processing runs in the background after the scan, on notes that are on the device.** A note not downloaded is skipped, as in the scan. After a write the note is read again so the screen shows its processed state.
- **Opening at a paragraph uses an Obsidian address that names the block.** The exact form is fixed after the check in task 1.1 on the iPhone, which tries `file=<name>#^<id>` (the `#^` encoded) on a note with a hand-written block id. If Obsidian cannot open a block, the action opens the note as before and the block id still serves the word-note links. A highlight with no block id opens the note.

## Risks / Trade-offs

- [Obsidian writes the note at the same moment as Radica] → The quiet period makes this rare, and the compare-before-save refuses to overwrite a change it can see. A write by Obsidian after the save is outside what Radica can detect, as in vault access.
- [Copying a note in Obsidian copies its ids] → The duplicate rule above.
- [Obsidian does not open a block from an address] → The note opens instead; checked first in task 1.1.
- [A note is edited by hand while Radica is closed, so a paragraph loses its id] → The next scan adds one; the identity of its highlights changes with it, which is accepted until word notes exist.
- [Processing rewrites a note that Obsidian has open on another device] → Obsidian reloads a changed file when its own copy is unchanged; checked on the phone in task 4.2.
