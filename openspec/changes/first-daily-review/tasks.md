Each task says who does it: (you) in Xcode or on the phone, (agent) the coding agent from the command line.

## 1. The package

- [ ] 1.1 (you) In Xcode, choose File > Add Package Dependencies, enter `https://github.com/open-spaced-repetition/swift-fsrs`, set the rule to Exact Version 6.0.0, and add the product FSRS to the target Radica; verify FSRS is listed under Frameworks, Libraries, and Embedded Content
- [ ] 1.2 (agent) Commit the project file and `Package.resolved`; verify the version is exactly 6.0.0 and the build and unit tests pass

## 2. History and schedule

- [ ] 2.1 (agent) Read and add history lines; verify unit tests in a temporary vault cover all three types, damaged, unknown and repeated lines, a last line without a line break, a failed write, and that existing text is unchanged
- [ ] 2.2 (agent) Calculate the schedule from the history; verify unit tests cover each grade, answers out of order, late answers, 23:58 and 00:02, both sides of 4:00, the change to summer time, travel to the west with a change of day after it, the due day, and values compared with py-fsrs for a few histories
- [ ] 2.3 (agent) Work out the queue; verify unit tests cover the order, 10 new in a day with some already answered, repeats shown early, a deleted meaning, and the time of the next review

## 3. Ids

- [ ] 3.1 (agent) Read and write ids in the word file layout; verify unit tests cover a definition over several lines, the user's own block id used as it is, Windows line endings, lines that lost their `>`, and all other text unchanged
- [ ] 3.2 (agent) Give out ids after a scan, history first; verify unit tests cover existing files, a new meaning, a stop between the two writes, an id put back, a copied id, the user's own block id at first use, a file that changes meanwhile, files or history still downloading, a missing history, and a history started again

## 4. The review

- [ ] 4.1 (agent) Add the review screen and its messages; verify unit tests cover the choice of sentence, an answer that was not saved and each message, and check Simulator screenshots before and after revealing, with nothing due, and at the largest text size
- [ ] 4.2 (agent) Add the button with its number to the main screen; verify a unit test covers the number, check a Simulator screenshot, and the build and unit tests pass
- [ ] 4.3 (agent) Update `README.md` (what it does, status, limits, credit for the package), `docs/data-model.md` (what is built, the settled schema, the day) and `docs/setup.md` (`reviews.jsonl`, leaving the ids, the package); verify none of them still calls daily review or ids planned

## 5. On the iPhone

- [ ] 5.1 (you) Review for three days in a row, once closing the app in the middle; verify the words you did not know come back the same day, no more than 10 are new each day, and the numbers make sense
- [ ] 5.2 (you) Delete Radica, install it again and choose the vault; verify the same number is waiting as before

## 6. Finish

- [ ] 6.1 (agent) Archive the change with `openspec archive` after the (you) tasks pass and before merging; verify `openspec validate --all` passes
