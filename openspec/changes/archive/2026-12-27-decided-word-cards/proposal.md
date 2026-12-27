## Why

Every highlighted word gets a card today, so words you have decided on are mixed with words that still need a meaning. The vault screen lists every note in the vault, which you do not use. This is the MVP's change to these screens (Issue #110 Spec: show only decided words as cards, and list words that need a meaning).

## What Changes

- Only words with a chosen meaning have a card.
- The vault screen shows three lists, in this order: words that need a meaning, sources, and words with a chosen meaning. Tapping a word opens its panel.
- Choosing a meaning takes a word off the first list once none of its sentences needs one, and gives it a card.
- A word with one sentence decided and another not has a card, still marked "Da decidere", and is also in the first list.
- When there are no cards but some words need a meaning, the main screen says so and opens the vault screen.
- **BREAKING**: the list of all notes and the screens for creating and editing a note by hand are removed. Radica still writes word files and processes sources, with the same protection against overwriting your edits.

Not in this change: suggesting meanings, or a queue that checks suggestions (Issue #89 Spec: queue for new senses).

## Capabilities

### New Capabilities

- `word-lists`: the lists of words on the vault screen, their order, and opening a word from them.

### Modified Capabilities

- `word-card`: only words with a chosen meaning have a card, and the main screen says when words are waiting for a meaning.
- `vault-access`: notes are no longer listed, opened, created or edited by hand in the app. The rules for reading and writing now describe sources and word files.

## Impact

- `CardsModel`, `ContentView`, `VaultSheet`, `VaultModel`, and a new view for the word lists.
- Removed: `VaultNoteView`, `NoteEditing`, and the helpers and tests that only they use.
- `README.md`, `docs/setup.md` and `docs/data-model.md`.
- No change to the files in the vault, and no new dependency.
