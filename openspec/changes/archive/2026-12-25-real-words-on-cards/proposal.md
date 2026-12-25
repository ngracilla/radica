## Why

The main cards still show built-in sample words, so there is nothing to learn from or judge. The app already finds highlights and looks them up; this change puts the results on the cards, with the screen design tried in mockups, so the developer can use it and decide what to improve (Issue #68 Spec: real words on the cards).

## What Changes

- The cards show the words highlighted in the vault's `sources`, one card for each word. **BREAKING**: sample words no longer appear in the app.
- When there are no words to show, the screen says why and what to do.
- A highlight the dictionary cannot confirm or find also gets a card, which says so and shows the sentence.
- The word panel is laid out as in the mockups:
  - tabs named "Significati", "Forme" and "Origine"
  - "Le tue frasi" with a link to each source, then the first sense, with the other senses folded
  - verb forms as a chosen set (present and past participle) with "Tutte le forme" for the rest
  - noun and adjective forms as a table
- Vault sources are now scanned, and so processed, when the app opens, not only when the vault sheet is opened.

Not in this change: word files (Issue #35 Spec: word-note-generation, next), choosing the sense that fits a sentence (Issue #62 Spec: sense-selection), choosing which verb forms to see (Issue #93 Choose which verb forms to see), pronunciation (Issue #38 Spec: pronunciation (source, audio and guide)), synonyms (Issue #76 Spec: synonyms and more examples), the abbreviation page (Issue #90 Page that explains the Italian abbreviations), levels and reviews, and the mockup's "Scrivi un significato" and "Scarta" buttons, which need saved word files.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `word-card`: cards come from the user's highlights instead of sample words, with states for when there are none.
- `word-detail`: new tab names and contents, the user's sentences with source links, folded senses, and verb forms in two levels.

## Impact

- `ContentView`, `WordCardView`, `WordDetailView`, `Word`, the sources views and the vault sheet in `Radica/Radica/`.
- New code that turns highlights into the list of cards, with unit tests.
- `README.md` status and use.
- No new dependency, and nothing new is written to the vault.
