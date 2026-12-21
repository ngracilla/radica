Each task says who does it: (you) in Xcode, the Simulator or on the phone, (agent) the coding agent from the command line.

## 1. Parser

- [ ] 1.1 (agent) Add the highlight parser: blocks with their kinds, skipping frontmatter, fenced code, math and inline code, finding `==text==` including expressions and several per block; verify unit tests with invented Italian text cover every scenario of "Highlights are found" and "Code, math and frontmatter are ignored"
- [ ] 1.2 (agent) Add the sentence and readable-text rules, including a highlight inside a link or bold text and abbreviations such as *sig.*; verify unit tests cover every scenario of "Highlights keep their context"

## 2. Scanning

- [ ] 2.1 (agent) Add the scan of the `sources` folder: subfolders included, other folders ignored, a missing folder reported, notes not on the device requested and marked; verify unit tests on a temporary vault cover every scenario of "Sources are scanned" and "Notes not on the device" and that every file is byte for byte unchanged after a scan

## 3. Screens

- [ ] 3.1 (agent) Add the Sources section to the vault sheet, a screen per source with its highlights and sentences, the open-in-Obsidian action, and a rescan when the app returns to the foreground; verify the build and unit tests pass and a Simulator screenshot shows the empty sources state
- [ ] 3.2 (you) In the Simulator, open the vault sheet and check the Sources section and its empty state

## 4. On the iPhone

- [ ] 4.1 (you) Clip two pages with the default template, one with a single word, an expression and a highlight in a list, and run the app on the iPhone; open Sources and check that each source shows the right number of highlights, each with the right sentence
- [ ] 4.2 (you) Open a source in Obsidian from the app and check that the right note opens
- [ ] 4.3 (you) Highlight another word in a source in Obsidian, return to the app, and check that it appears; check that no note gained a `radica_` property
- [ ] 4.4 (agent) Apply what 4.1 to 4.3 found, such as Markdown that is not cleaned well, and verify the unit tests pass

## 5. Ship

- [ ] 5.1 (agent) Archive the change with `openspec archive`, after the (you) tasks pass and before merging; verify `openspec/specs/highlight-extraction` exists and `openspec validate --specs` passes
- [ ] 5.2 (agent) Open a pull request that says `Fixes #20` and links the change; verify the pull request is created
