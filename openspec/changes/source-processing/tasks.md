Each task says who does it: (you) in Xcode, the Simulator or on the phone, (agent) the coding agent from the command line. After a change to the code, rebuild and run from Xcode before a (you) check.

## 1. Before building

- [x] 1.1 (you) In Obsidian on the iPhone, add `^test1` after a paragraph by hand in a note, then open `obsidian://open?vault=<vault name>&file=<note name>%23%5Etest1` from Safari or Notes; check whether Obsidian opens the note at that paragraph, and tell the coding agent the result. Result: it opens at the paragraph

## 2. Reading

- [ ] 2.1 (agent) Make the parser report each paragraph's existing block id and whether it is a plain paragraph, and remove the id from the readable sentence and paragraph; verify unit tests cover every scenario of "Readable text without block ids" and a paragraph with an id of its own
- [ ] 2.2 (agent) Give each highlight an identity made of the note's `radica_id`, the block id, the text and the occurrence, and read `radica_id` and `radica_processed` from the frontmatter; verify unit tests cover every scenario of "Highlights have a stable identity"

## 3. Processing

- [ ] 3.1 (agent) Add the pure processing function: frontmatter properties and block ids in one edit, existing ids kept, new ids avoiding those in the note, only plain paragraphs, line endings kept, nothing else changed; verify unit tests cover every scenario of "Sources are processed automatically" and "Only plain paragraphs get a block id" and that notes without highlights, or with only list highlights, come back unchanged
- [ ] 3.2 (agent) Add the quiet period, the compare-before-save write, skipping notes not on the device, and the duplicate `radica_id` rule, and call them after the scan; verify unit tests on a temporary vault cover every scenario of "Notes are processed only when quiet", "Processing never overwrites newer text" and "Copied notes get their own id", and that no file outside `sources` is touched
- [ ] 3.3 (agent) Show whether each source is processed and open a processed highlight at its paragraph with the block address task 1.1 confirmed; verify the build and unit tests pass and the address for a block is covered by a test

## 4. On the iPhone

- [ ] 4.1 (you) Clip a page, highlight several words, one of them in a list item, open the app, wait at least 3 minutes with the app open, and open the app again; check in Obsidian that the note has `radica_id` and `radica_processed`, a block id at the end of each plain paragraph with a highlight, no id on the list item, and nothing else changed
- [ ] 4.2 (you) With the same note open in Obsidian, highlight another word in a plain paragraph, return to the app straight away and check that the word is listed and the note is not yet written; wait 3 minutes, return again, and check that its paragraph has a block id
- [ ] 4.3 (you) Open a processed highlight from the app and check that Obsidian opens at its paragraph, and that a list-item highlight, which has no block id, opens the note
- [ ] 4.4 (you) Copy a processed note in Obsidian, return to the app after the quiet period, and check that the two notes have different `radica_id` values
- [ ] 4.5 (agent) Apply what 4.1 to 4.4 found, and add a line to the README that Radica writes `radica_id`, `radica_processed` and block ids into sources; verify the unit tests pass

## 5. Ship

- [ ] 5.1 (agent) Archive the change with `openspec archive`, after the (you) tasks pass and before merging; verify `openspec/specs/source-processing` exists and `openspec validate --specs` passes
- [ ] 5.2 (agent) Open a pull request that says `Fixes #32` and links the change; verify the pull request is created
