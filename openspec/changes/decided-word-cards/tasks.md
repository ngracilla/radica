Each task says who does it: (you) on the phone, (agent) the coding agent from the command line.

## 1. Cards

- [x] 1.1 (agent) Derive the decided words and the words to decide from the deck, and record when a lookup has finished; verify unit tests cover a word with no, some and all sentences decided, a phrase the dictionary does not have, a saved word that is no longer highlighted, a deleted word file, word files not read yet, the order of both lists, and a forgotten vault
- [x] 1.2 (agent) Show only decided words as cards, and say on the main screen how many words need a meaning, with a button to the vault screen; verify unit tests cover the new state and its place among the other reasons, and check a Simulator screenshot

## 2. Vault screen

- [x] 2.1 (agent) Show "Needs a meaning" before Sources and "Words" in place of Notes, with rows that open the word's panel, and the progress, downloading and empty texts; verify unit tests cover which text or list is shown, and check Simulator screenshots with undecided and decided words, with nothing to decide, and at the largest text size
- [x] 2.2 (agent) Keep the panel open when a choice made from the first list moves the word to Words; verify a unit test covers finding the word before and after the choice
- [x] 2.3 (agent) Remove the note list, the note editor and the code and tests only they use; verify a search finds no use of the removed names, and the build and unit tests pass

## 3. Documents

- [ ] 3.1 (agent) Update `README.md` (what it does, the diagram, status and limits), `docs/setup.md` (copies of a changed note) and `docs/data-model.md` (which words have cards); verify none of them says that every highlight has a card or that Radica keeps a copy of a changed note

## 4. On the iPhone

- [ ] 4.1 (you) Open the vault screen, tap a word under "Needs a meaning" and choose its meaning: the panel shows it, the word moves to "Words", and it has a card when you close the vault screen

## 5. Finish

- [ ] 5.1 (agent) Archive the change with `openspec archive` after the (you) task passes and before merging; verify `openspec validate --all` passes
