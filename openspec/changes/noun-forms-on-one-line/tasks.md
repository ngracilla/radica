Each task says who does it: (you) on the phone, (agent) the coding agent from the command line. There are no (you) tasks, because unit tests and Simulator screenshots cover this change.

## 1. Rules

- [ ] 1.1 (agent) Keep both genders of a noun in `Word`; verify unit tests cover one gender, both and none, and that the abbreviation for both is still "s."
- [ ] 1.2 (agent) Add the definite article for a form, sharing the spelling rule with the highlight resolver; verify unit tests cover *il, lo, l', la, i, gli, le*, *iena*, *iato* and *dei*, and that the existing highlight tests pass unchanged
- [ ] 1.3 (agent) Build a noun's lines; verify unit tests cover every scenario in the spec, and *imprenditori*, *somaro*, *consumista*, a quoted *inv* and a form without letters

## 2. Word panel

- [ ] 2.1 (agent) Show the lines for nouns and keep the table for adjectives, removing the noun cases from `nominalForms`; verify the build and unit tests pass, and check Simulator screenshots of a noun with one gender, a noun with two and an adjective, at normal and largest text size
- [ ] 2.2 (agent) Compare the lines with the built dictionary for *radice*, *gatto*, *cantante*, *signore*, *uovo*, *braccio*, *bottiglia* and *swahili*; verify each matches the spec

## 3. Finish

- [ ] 3.1 (agent) Check whether `README.md` describes the forms in a way that has changed, and update it if so; verify the pull request body says what changed or that nothing did
- [ ] 3.2 (agent) Archive the change with `openspec archive` after QA passes and before merging; verify `openspec validate --all` passes
