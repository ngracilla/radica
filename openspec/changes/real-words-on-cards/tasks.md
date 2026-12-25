Each task says who does it: (you) in Xcode, the Simulator or on the phone, (agent) the coding agent from the command line. After a change to the code, rebuild and run from Xcode before a (you) check.

## 1. Words from highlights

- [x] 1.1 (agent) Let `Word` cover words without a definition and sentences with their note path and block id, remove `synonyms`, and add the function that builds the cards from sources and lookup results; verify unit tests cover grouping, the same lemma as verb and noun, unconfirmed and not found, order, repeated sentences and the same sentence in two sources
- [x] 1.2 (agent) Keep earlier lookup results while a new load runs; verify a unit test shows the results stay available during a second load

## 2. Cards

- [x] 2.1 (agent) Share one `SourcesModel` between the main screen and the vault sheet, show cards from the user's highlights, and add the debug launch arguments for sample words and a vault path; verify the unit tests pass and a Simulator screenshot of a fixture vault shows its words
- [x] 2.2 (agent) Add the messages for no vault, no `sources`, no highlights, unreadable notes, downloading, looking up and no dictionary; verify unit tests cover which state is chosen and Simulator screenshots show the no-vault and no-highlights screens

## 3. Word panel

- [x] 3.1 (agent) Lay out "Significati" and "Origine" as in the mockups, with "Le tue frasi", source links, folded senses and the text for words without a definition; verify with Simulator screenshots of a found and an unconfirmed word
- [x] 3.2 (agent) Add the verb, noun and adjective form tables and "Tutte le forme"; verify unit tests cover the table layout and Simulator screenshots show a verb, all its forms and a noun, including at the largest text size
- [x] 3.3 (agent) Update `README.md` status and use; verify it no longer says the cards show sample words

## 4. On the iPhone

- [ ] 4.1 (you) Run the app and swipe through your cards: they are the words you highlighted, and their definitions, forms and sentences are readable
- [ ] 4.2 (you) Tap "Apri la fonte": Obsidian opens the page; highlight another word there, wait, return to Radica and find its card

## 5. Ship

- [ ] 5.1 (agent) Archive the change with `openspec archive`, after the (you) tasks pass and before merging; verify `openspec validate --specs` passes
