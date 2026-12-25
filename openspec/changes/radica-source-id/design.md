## Context

`SourceProcessing` reads and writes the property by name; `SourceScanner` reads it into each `Source`, which highlight identity and copy detection use. `SourceProcessor` already handles the quiet period and compare-before-save. `radica_processed` also decides which of two copied notes keeps its id.

## Goals / Non-Goals

**Goals:**
- The rename uses the existing processing path, so it inherits its safety rules.

**Non-Goals:**
- `radica_word_id` and word cards (#35).
- A general mechanism for migrating properties.
- Renaming properties in notes outside `sources`.

## Decisions

- **The app renames, as part of processing.** A note with `radica_id` and no `radica_source_id` needs processing, whether or not it still has highlights. Alternative: the developer edits the notes by hand. Rejected: #78 asks for the app to do it, and it is easy to miss a note or mistype a value.
- **The line is renamed where it is.** Only the key changes; the value, its quoting, the line's position and its line ending stay. Removing the property and adding a new one would move it and could rewrite the value.
- **A rename alone leaves `radica_processed` as it was.** Updating it would change which of two copies counts as processed first. When the note also needs block ids, it is updated as usual.
- **Reading prefers the new name and falls back to the old.** This keeps identities stable for notes not yet renamed, such as one changed a minute ago.
- **With both properties present, `radica_source_id` is used and `radica_id` is left alone.** Radica never writes both, so the old one was added by someone else.
- **The Swift names follow the property** (`radicaID` becomes `sourceID`), so that word ids are not confused with them later.

## Risks / Trade-offs

- [Every processed source is edited once, and iCloud syncs each edit] → Few notes exist today, and each edit is one line.
- [The same note is renamed on two devices] → Both write the same text; compare-before-save and the existing conflict handling cover the rest. Only the iPhone runs Radica today.
- [The fallback stays in the code] → It is a few lines. Remove it once no vault has the old name, if ever.

## Migration Plan

Build to the iPhone and open the app; after the quiet period the sources are renamed. To roll back, an older build would treat renamed notes as unprocessed and give them new ids, so rename the property back by hand first. No cards depend on the ids yet.
