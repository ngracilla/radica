Each task says who does it: (you) in Xcode, the Simulator or on the phone, (agent) the coding agent from the command line.

## 1. File operations

- [x] 1.1 (agent) Add coordinated read, create-without-overwrite, and save-with-comparison that keeps both versions, and listing of notes without hidden files, in a `Vault` folder; verify unit tests cover each scenario in the spec using temporary folders
- [x] 1.2 (agent) Add setting a frontmatter property; verify unit tests cover a note with frontmatter, an existing property and a note without frontmatter
- [x] 1.3 (agent) Add keeping a conflicting iCloud version as a note beside the original and the not-downloaded state with a download request, behind a small interface so tests can fake them; verify the tests pass

## 2. Vault selection and screen

- [x] 2.1 (agent) Add choosing, saving, reopening and forgetting the vault, including a vault that can no longer be opened; verify unit tests cover reopening and forgetting with a fake store, and the build succeeds
- [x] 2.2 (agent) Add the sheet with the folder button, the note list, a note screen that checks for outside changes on return to the foreground, and the messages for downloading and kept copies; verify the build and unit tests pass and a Simulator screenshot shows the empty state
- [x] 2.3 (you) In the Simulator, open the sheet and check the empty state and that choosing a folder from Files works

## 3. On the iPhone

- [x] 3.1 (you) Create a new vault in iCloud Drive with a few notes, with Keep Downloaded on and cellular data allowed for iCloud Drive; run the app on the iPhone, choose the vault, relaunch, then restart the phone, and check it reopens without a prompt
- [x] 3.2 (you) Check that reading, creating, saving and a frontmatter edit show correctly in Obsidian, and that an Obsidian edit appears on returning to the app
- [x] 3.3 (you) Run this twice, once with the Obsidian edit made on the iPhone (switch to the app within 2 seconds) and once on the Mac. Each time: open a note in the app and type your own line without saving, edit the same note in Obsidian with a different line, return to the app and save. Check that the note holds Obsidian's line and a "(Radica copy …)" note holds yours, also after reopening the note, and tell the agent the result
- [x] 3.4 (you) Create a note on the Mac and check it appears in the list, and clip a page with the Web Clipper on the Mac and the iPhone and check it appears; create 1,000 notes with a script the agent provides and check the list opens in about 2 seconds
- [x] 3.5 (agent) Apply what 3.3 and 3.4 found and verify the unit tests pass; if text can still be lost, revise the design before continuing

## 4. Ship

- [x] 4.1 (agent) Document the per-device setup (Keep Downloaded, cellular data for iCloud Drive) in the README; verify `openspec validate vault-access --strict` and `openspec validate --specs` pass
- [x] 4.2 (agent) Open a pull request that says `Refs #19` and links this change; verify Copilot's review is requested
