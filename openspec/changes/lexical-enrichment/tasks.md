Each task says who does it: (you) in Xcode, the Simulator or on the phone, (agent) the coding agent from the command line. After a change to the code, rebuild and run from Xcode before a (you) check.

## 1. The dictionary

- [ ] 1.1 (agent) Add the schema file and the build script, with the data cache and the generated file ignored by Git; verify by running the script that it downloads, builds the file and prints counts of lemmas, senses, forms and phrases, and that `git status` shows neither the cache nor the file
- [ ] 1.2 (agent) Add the dictionary reader and a tiny fixture dictionary of invented entries made from the same schema; verify unit tests cover lookups of forms to lemmas, an entry's fields, a phrase entry, and the missing-file state of "Works offline from a bundled dictionary"
- [ ] 1.3 (agent) Add a "Dictionary data" section to the README naming each source, its licence, the credit and share-alike terms, and the build command; verify the section is present and the repository holds no word list or private note

## 2. Resolving a highlight

- [ ] 2.1 (agent) Resolve a single word from the language tools' reading of its sentence and the dictionary candidates; verify unit tests with a fake tool cover every scenario of "Dictionary form of a single word", including the noun or verb reading and an unknown word
- [ ] 2.2 (agent) Resolve verbs with an auxiliary or pronoun, reflexive verbs, and nouns with an article; verify unit tests cover every scenario of "Verbs with an auxiliary or pronoun" and "Nouns with an article"
- [ ] 2.3 (agent) Add the phrase rules, including a phrase the dictionary has, an inflected verb phrase, a reflexive verb phrase, a noun phrase that must not become an infinitive, and an unlisted phrase marked "Unconfirmed"; verify unit tests cover every scenario of "Phrases are one unit" and one test uses Apple's real language tools

## 3. Word data

- [ ] 3.1 (agent) Assemble the word data: part of speech, gender, auxiliary, first definition with the other senses, origin, forms labelled in Italian, the source sentence as the first example, and the source of each field; verify unit tests cover every scenario of "Word data from a highlight", "Forms labelled in Italian", "The source sentence is the first example" and "Each field records its source"
- [ ] 3.2 (agent) Add the not-found outcome and make the `Word` for the existing card and panel from it; verify unit tests cover "Highlights that cannot be resolved are kept" and that the existing card and panel tests still pass

## 4. Screens

- [ ] 4.1 (agent) Show each highlight's dictionary form and first definition, the quiet "Unconfirmed" mark and "Couldn't find this one" line, the missing-dictionary message, and the opening of the word's panel on a source's screen, worked out in the background when the screen opens; verify the build and unit tests pass and a Simulator screenshot shows the missing-dictionary state

## 5. On the Mac and the iPhone

- [ ] 5.1 (you) Run the build script on your Mac and check that it finishes and prints counts of lemmas, senses, forms and phrases that look plausible (hundreds of thousands of lemmas), then rebuild the app in Xcode
- [ ] 5.2 (you) In the Simulator, open a source with highlights and check that each highlight shows a dictionary form and a first definition, and that choosing them opens the word's panel with the forms and origin
- [ ] 5.3 (you) On the iPhone, clip or open pages with highlights of: a noun in the plural, a verb with an auxiliary (*ho …*), a reflexive verb, a fixed expression, and a free phrase; check each shows the right dictionary form, that the verb shows its auxiliary, that a free phrase is marked "Unconfirmed", that a word the dictionary lacks says "Couldn't find this one" and is still listed, and that nothing sends data off the phone (airplane mode)
- [ ] 5.4 (agent) Apply what 5.2 and 5.3 found, such as a phrase rule that guesses wrong or a form label that is missing; verify the unit tests pass

## 6. Ship

- [ ] 6.1 (agent) Update the README: the status (what the app now does with highlights and word data), the layout table (the dictionary folder and `scripts/`), the setup steps (building the dictionary before running the app) and the requirements; verify every statement matches the app and the build script, and that no private word or note is in it
- [ ] 6.2 (agent) Archive the change with `openspec archive`, after the (you) tasks pass and before merging; verify `openspec/specs/lexical-enrichment` exists and `openspec validate --specs` passes
- [ ] 6.3 (agent) Open a pull request that says `Fixes #34` and links the change; verify the pull request is created
