## Why

The app only shows a greeting. The word card is the screen that later work (word detail, Lock Screen widget, review) builds on, so its typography, layout and word data shape should be settled first, on sample words, before any real data source exists.

## What Changes

- Replace the launch screen with a full-screen word card in a poster style, on a deep green-black ground: a very large serif word and its pronunciation at the top, the part of speech and a large serif Italian definition at the bottom.
- Bundle the Instrument Serif font (SIL Open Font License) for the word and definition.
- Swipe horizontally to move between cards.
- Add a word model and 5 to 10 hand-written Italian sample words built into the app.

Not included: audio, action buttons, a tab bar, an English definition, examples or other detail content, a light appearance, saving or loading words, vault access and review.

## Capabilities

### New Capabilities
- `word-card`: presents one word at a time as a readable card and lets the user move through a set of words.

### Modified Capabilities
- `app-foundation`: the launch screen is the word card instead of a screen showing the app name.

## Impact

- `Radica/Radica/`: new word model, sample words, card views and a bundled font with its license; `ContentView.swift` changes.
- `Radica/RadicaTests/`: tests for the sample words and card text.
- One new bundled font file; no code dependencies and no project file changes.
