## Why

*diede* in *diede la colpa* was looked up as the noun *dare* instead of the verb (#101). The bundled dictionary is at fault: the build script links a verb form to every entry with the same spelling, whatever its part of speech. The script also leaves out every word that Italian Wiktionary lists without a definition, so common verbs such as *stampare* and *inseguire* are not found at all.

## What Changes

- A written form that a source gives for a verb, noun, adjective or adverb leads only to entries of that part of speech.
- Words without a definition are kept in the dictionary (about 6,300, of which 830 verbs). Their highlights show the dictionary form and say there is no definition.
- The build script gets tests, the built dictionary gets checks for named words, and its coverage is measured against public annotated Italian text, with lowest accepted figures.
- The language tools' readings are checked on the iPhone.

Not in this change: a source of expressions and naming a phrase by its infinitive (#103), and definitions for words that have none (#75).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `lexical-enrichment`: forms lead only to their own part of speech, words without a definition are found and shown, and the dictionary's quality is checked.

## Impact

- `scripts/build-dictionary.py`, new script tests and a new dictionary check script
- The lookup order in the app and the highlight line on a source's screen
- `dictionary.sqlite` must be rebuilt before building the app
- Test data: the Universal Dependencies ISDT and PUD test sets, downloaded to the ignored cache and not committed
- `README.md`, `docs/setup.md`, `AGENTS.md`
