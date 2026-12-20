## Why

Radica builds a lexicon from real reading, and the reading lives in an Obsidian vault. Until the app can open that vault, keep access to it and write to it without losing text, nothing else that depends on notes (the reader, the inbox, word notes) can be built. The vault spike (#11) tested iCloud Drive on the iPhone and found it good enough, and #12 chose it. This change turns that result into the real feature. Issue: #19.

## What Changes

- The user picks the vault folder once. The app keeps access across relaunches and restarts.
- The app lists the vault's Markdown notes and reads each note's text.
- The app creates notes and saves edits. A save never overwrites a note that has changed since the app loaded it: both versions are kept.
- The app shows edits made in Obsidian when it returns to the foreground.
- A note that is not yet on the device gets a clear state and a download request.
- A small screen to choose or forget the vault.

Not included: reading and marking words (#20), the inbox, parsing frontmatter into word data, the Obsidian Web Clipper template, Mac and iPad access (Phase 2), and any other sync method. Obsidian Sync is ruled out (#12).

## Capabilities

### New Capabilities
- `vault-access`: choosing a vault folder, keeping access to it, and reading, creating and saving notes in it without losing text.

### Modified Capabilities

None.

## Impact

- `Radica/Radica/`: a vault service and a vault screen are added; the app gets a way to reach the screen.
- `Radica/RadicaTests/`: tests for the file operations.
- No new dependencies. No iCloud capability and no project file changes: the folder is opened through the document picker, which needs none.
- Setup on each device, documented in the README or the design: Keep Downloaded on the vault folder, and cellular data allowed for iCloud Drive.
