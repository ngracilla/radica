## Context

The vault spike (#11) tested a vault in iCloud Drive on an iPhone, using a throwaway debug screen kept on the local branch `spike/vault-access`. It passed: reopening after relaunch and restart, reading, writing, seeing Obsidian's edits, reaching the Mac in about a second, and keeping both versions of a conflicting edit. #12 chose iCloud Drive. The app runs on the main actor by default, targets iPhone, and signs with a free Personal Team, which has no iCloud capability; the document picker needs none.

The spike left some checks untested: saving within about 2 seconds of an Obsidian edit (one early attempt lost the app's text and the cause was not found), a note not yet downloaded, and the speed of listing about 1,000 notes. They are verified here.

## Goals / Non-Goals

**Goals:**
- File operations that a later reader and inbox can call, with the no-lost-text rule enforced in one place.
- Everything about the folder (bookmark, listing, reading, saving) testable without a device where possible.

**Non-Goals:**
- Parsing notes into words or word data, and any product screen for reading.
- Mac and iPad access: a sandboxed Mac app needs a security-scoped bookmark and a way to relink the vault, which belong to Phase 2.
- Watching the folder while the app is in the foreground. Checking on return to the foreground was enough in the spike.

## Decisions

- **Plain folder, no sync code.** The app reads and writes files and leaves syncing to iCloud. Alternative: a database mirror of the vault, rejected because the vault is the source of truth.
- **Bookmark kept in the app's preferences.** The spike's way of saving the picked folder worked across relaunch and restart. Alternative: the Keychain, which adds nothing for a folder reference.
- **File coordination on every read and write**, so the app cooperates with iCloud and Obsidian.
- **Saving compares before writing.** A save reads the note inside the coordinated write and writes only if it still equals the text that was loaded; otherwise the app's text goes to a new note named `<name> (Radica copy <timestamp>).md` beside it. Alternatives: last write wins, which loses text; a merge, which is more than a single-line change needs and risks mangling a note.
- **A known limit, stated plainly.** Obsidian may write a moment after the user stops typing, or hold an old copy of a note. If it writes after Radica has saved, it can replace Radica's text, and Radica cannot tell that write from the user editing the note on purpose. The first spike attempt may have been this. The save re-reads the note immediately before writing, which closes the gap before the save and nothing after it. Alternatives: a private copy of every save, which needs a place to recover it from, and a copy note on every save, which clutters the vault. Neither is added now; if text is lost this way in real use, revisit.
- **Most writing goes elsewhere.** Radica is expected to keep its review state in its own files and to touch vault notes rarely: creating a note, setting a property, saving an edit. That keeps the exposure to the limit above small.
- **iCloud conflict versions** are read when a note is loaded and kept as notes beside the original.
- **Not downloaded:** the app asks iCloud for the file and shows a downloading state instead of reading, which would block.
- **Listing** walks the folder without hidden files, on a background task, so a large vault does not freeze the screen.
- **Where it lives:** a `Vault` folder in the app code, separate from the screens. The spike's file helper, its saving rules and their tests are the starting point, rewritten for this feature and not copied wholesale.
- **Entry point:** a small folder button over the word cards opens a sheet to choose or forget the vault and see its notes. Alternative: a tab bar, which waits for the navigation design.

## Risks / Trade-offs

- [Obsidian writes an old copy of a note after Radica saved, and Radica's text is lost] → Accepted and documented: the app cannot detect a write that happens after its save. Writes to vault notes are rare. Test a quick switch between the apps on the iPhone, and report on #19 if text is lost.
- [A copy beside the original clutters the vault] → Copies are rare and named so they can be found; the user is told when one is made.
- [A free Personal Team install expires after 7 days] → Reinstall from Xcode.
- [Files stay in iCloud and are not on the phone] → Keep Downloaded and cellular data for iCloud Drive are documented setup; the app still handles the missing file.
