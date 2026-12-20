## Why

The card shows a word together with its definition, so there is no chance to recall the meaning first. Moving the definition into a panel lets the user test themselves, and gives examples, forms and origin a place to live. Issue: #22.

## What Changes

- The card shows the word, pronunciation and part of speech, with a hint. The definition is no longer on it.
- A tap, or a swipe up, opens a closable panel with the definition and three tabs: Esempi, Forme, and Parole e origine.
- Sample words gain examples, forms, synonyms and origin.

Not included: "did you remember?" buttons, audio, a link from an example to its source passage (there is no source to open yet), and actions such as share or save.

## Capabilities

### New Capabilities
- `word-detail`: a panel with a word's definition, examples, forms, synonyms and origin.

### Modified Capabilities
- `word-card`: the card no longer shows the definition.

## Impact

- `Radica/Radica/`: the word model, sample words, card view and pager change; a panel view is added.
- `Radica/RadicaTests/`: tests for the new word data.
- No new dependencies and no project file changes.
