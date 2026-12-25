## Why

Radica finds highlights and gives them a stable identity, but a highlight is only text and a sentence. A word card needs the dictionary form, a definition, forms and an origin, and the word card the app shows today runs on invented sample data. This change turns a highlight into real word data, so that cards and word notes (#35) can be made from reading. Issue: #34. The spike behind it is #14.

## What Changes

- Radica resolves each highlight to a dictionary form: Apple's language tools propose it, and a bundled dictionary built from Italian Wiktionary and Morph-it! confirms it or supplies candidates.
- A verb with an auxiliary or pronoun is resolved to the verb and records the auxiliary it takes; a noun with an article is resolved to the noun; a highlighted phrase is one unit, named by its infinitive when it is verb-led.
- Word data for the chosen entry: part of speech, gender, definition (the first sense, with the other senses kept), forms labelled in Italian, and origin. The highlight's own sentence is the first example.
- Each field records where it came from, and a phrase that the dictionary does not have is marked "Unconfirmed".
- A highlight that cannot be resolved is still listed with its text and sentence, with a quiet line saying "Couldn't find this one".
- A script builds the dictionary file from the public downloads; the file is bundled in the app so lookups run offline. It is built locally and kept out of Git (#61).
- Each highlight in a source's screen shows its dictionary form and first definition, and opens the word's panel.

Not included: choosing the sense that fits the sentence (#62), showing the source of each field and credit in the app (#60), word notes in the vault (#35), pronunciation (#38), synonyms (the dictionary lists them per entry, not per sense, so they wait for #62), extra example sentences, and the Apple Intelligence requirement (#62).

## Capabilities

### New Capabilities
- `lexical-enrichment`: turning a highlight into word data, with each field's source, from a bundled dictionary.

### Modified Capabilities

None.

## Impact

- `scripts/`: a script that downloads Italian Wiktionary and Morph-it! and builds the dictionary file; the README names the data, its licences and how to build it.
- `Radica/Radica/Dictionary/`: reading the dictionary file (SQLite, no new dependency), lemma resolution, phrase rules, and assembling word data. The generated file is ignored by Git.
- `Radica/Radica/Highlights/`: the source screen shows word data and opens the word's panel.
- `Radica/Radica/Word.swift`: the word model gains what the data needs (auxiliary, other senses, sources); the existing card and panel keep working.
- `Radica/RadicaTests/`: tests on a tiny fixture dictionary of invented entries, so tests do not need the real file.
- The data is CC BY-SA (Wiktionary) and CC BY-SA 2.0 or LGPL (Morph-it!); credit and share-alike apply to the generated file.
