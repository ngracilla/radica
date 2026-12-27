Each task says who does it: (you) on the phone, (agent) the coding agent from the command line. Start after the build of Issue #101 Verb forms can be looked up as nouns, such as diede, has merged.

## 1. Word files

- [ ] 1.1 (agent) Read and write the word file layout; verify unit tests cover reading back every part-of-speech, gender and auxiliary, text with Markdown characters, notes and properties added by the user, Windows line endings, lines that lost their `>`, and a file without `radica_word_id` being ignored
- [ ] 1.2 (agent) Add the edits: add a sentence to a new or existing meaning, move it, and remove an emptied dictionary definition; verify unit tests show new lines staying inside the box, all other text unchanged, and an own or rewritten definition kept
- [ ] 1.3 (agent) Match highlights to saved sentences; verify unit tests cover a block id added later, an edited sentence, a list item, the same sentence in two pages, in two paragraphs with and without block ids, a block id that is gone, the same word twice in a sentence, and a deleted line
- [ ] 1.4 (agent) Save to the vault: find or name the file, create `words`, apply again when the file changed, and move between words; verify unit tests in a temporary vault cover a taken name, a change between reading and saving, a failed write for a first and a changed choice, a move that stops half way, and the new file being written before the old one is changed

## 2. Cards

- [ ] 2.1 (agent) Read `words` in the vault scan and build the cards from the choices; verify unit tests cover a corrected word, a word whose page is deleted, a deleted word file with and without its highlight, the order, a missing dictionary, a relaunch, an edit made in Obsidian, files still downloading, and a vault without `words`
- [ ] 2.2 (agent) Mark cards "Da decidere"; verify unit tests cover a word with no, some and all sentences decided, and check a Simulator screenshot

## 3. Choosing

- [ ] 3.1 (agent) Show chosen meanings, sentences to decide and the dictionary's definitions in "Significati", with "Apri la fonte" only when the page exists; verify a unit test covers a deleted page, and check Simulator screenshots of a word with nothing chosen, one with a choice and one the dictionary does not have, including at the largest text size
- [ ] 3.2 (agent) Add the screen for choosing, with other entries, a typed dictionary form and an own definition, and the messages for a failed save and files still downloading; verify unit tests cover which definitions are offered, and check Simulator screenshots
- [ ] 3.3 (agent) Use the same words and choices on the source screen; verify a unit test covers a highlight with a chosen meaning, and the build and unit tests pass
- [ ] 3.4 (agent) Update `README.md` (status, what it does, use) and check `docs/data-model.md` against what was built; verify neither says that nothing is saved

## 4. On the iPhone

- [ ] 4.1 (you) Choose a meaning for a few real words, including one where you write your own and one where you correct the word; quit and reopen Radica, and your choices are still there. Then delete a test page in Obsidian: its saved word still has a card
- [ ] 4.2 (you) Open one of the new files in Obsidian: it reads well and its link opens the page. Edit the definition, return to Radica, and your text is shown

## 5. Finish

- [ ] 5.1 (agent) Archive the change with `openspec archive` after the (you) tasks pass and before merging; verify `openspec validate --all` passes
