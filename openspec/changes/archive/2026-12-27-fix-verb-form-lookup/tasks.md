## 1. Build script

- [x] 1.1 (agent) Add `scripts/test_build_dictionary.py`, building from invented entries in which a noun and a verb share a spelling, with "form of" and Morph-it! forms; verify with `python3 -m unittest discover -s scripts` that the part-of-speech tests fail against the current script
- [x] 1.2 (agent) Link "form of" and Morph-it! forms only to entries of the same part of speech; verify the tests of 1.1 pass
- [x] 1.3 (agent) Keep undefined nouns, verbs, adjectives and adverbs, numbered after the defined entries; verify script tests cover a verb without a definition, a defined entry preferred, and an undefined "form of" entry not added

## 2. Checks on the built dictionary

- [x] 2.1 (agent) Add `scripts/check-dictionary.py`: *diede*, *fece*, *andò* and *ebbe* lead only to verbs; *sapeva*, *poteva* and *voleva* lead to their verb; *stampare*, *inseguire* and *suscitare* are found; coverage on the two test sets meets the figures in design.md. Verify it fails on the current dictionary and passes on a rebuilt one. If a figure is missed, stop and report

## 3. App

- [x] 3.1 (agent) Show the dictionary form and a "no definition" line under a highlight whose entry has none, opening the panel; verify a unit test covers the word data of such an entry and the build and unit tests pass
- [x] 3.2 (agent) Add a unit test that prints the language tools' readings for invented sentences, including one with *diede*; verify it runs in the Simulator

## 4. iPhone checks

- [x] 4.1 (you) In Xcode, run the readings test on your iPhone and give the agent the printed lines; if the agent adds a request for the language data, run it again
- [x] 4.2 (agent) Record the result on Issue #101; if there were no readings, add the request for the Italian language data and verify the build and unit tests pass
- [x] 4.3 (you) Run the app on your iPhone after the dictionary is rebuilt: the *diede* highlight shows the verb *dare*

## 5. Finish

- [x] 5.1 (agent) Update `README.md`, `docs/setup.md` (the check and its test data) and `AGENTS.md` (the script test command). In `README.md`, add a clear Mermaid diagram of the resources used and the path from a highlighted word in the vault to its word card. Verify the commands as written run, each step of the diagram matches the code, and the diagram renders on GitHub
- [x] 5.2 (agent) Archive the change with `openspec archive` and verify `openspec validate --all` passes
