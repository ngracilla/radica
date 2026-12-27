Each task says who does it: (you) on the phone, (agent) the coding agent from the command line.

## 1. Word files

- [x] 1.1 (agent) Read and write the `root` property, adding or replacing only its line; verify unit tests cover a new file, a file without a root, a changed root, a root corrected by hand, a file with Windows line endings, and that notes and other properties are unchanged
- [x] 1.2 (agent) Save a meaning with its root under the word that was read, and count the root's definitions as dictionary definitions when a meaning is left empty; verify unit tests cover *corpicino* with *corpo* in two sentences, one file and no file for *corpo*, and a file that changes while saving

## 2. Choosing

- [x] 2.1 (agent) Offer the root's definitions for every sentence of a word with a root; verify unit tests cover a second sentence, a root with two entries, and a root the dictionary does not have
- [x] 2.2 (agent) Change the caption for a word the dictionary does not have, and add the choice between staying on the word and moving the sentence; verify unit tests cover both results and a word the dictionary has, and check Simulator screenshots at normal and largest text size

## 3. Word panel

- [x] 3.1 (agent) Show the root under the title and name it above its definitions; verify unit tests cover a word with and without a root, and check Simulator screenshots at normal and largest text size

## 4. Documents

- [x] 4.1 (agent) Update `README.md` (what it does, status) and `docs/data-model.md` (the `root` property); verify both describe the behavior in the specs

## 5. On the iPhone

- [ ] 5.1 (you) Delete the *corpicino* sentence from `corpo.md` in Obsidian, or the file if it holds nothing else. In Radica, open *corpicino*, enter *corpo* and choose a meaning: the card is *corpicino* and its panel says "da corpo". The other *corpicino* sentence offers the meanings of *corpo* straight away

## 6. Finish

- [ ] 6.1 (agent) Archive the change with `openspec archive` after the (you) task passes and before merging; verify `openspec validate --all` passes
