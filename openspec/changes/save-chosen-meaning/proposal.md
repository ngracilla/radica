## Why

Radica shows the dictionary's first definition, which is not always the meaning in your sentence, and it saves nothing you decide. Choosing a meaning and keeping it in the vault makes the app usable every day (Issue #105 Spec: choose a word's meaning and save it to a word file, the last part of the MVP).

## What Changes

- In the word panel, each of your sentences without a meaning offers "Scegli il significato": tap a dictionary definition or write your own.
- When Radica picked the wrong word, you can choose another dictionary entry or type the right dictionary form.
- Choosing creates or updates one file for the word in `words/`, holding the meaning, your sentence and a link to its source.
- The choice is read back from the file, so it is there after a relaunch, and so are the edits you make to the file in Obsidian.
- You can change a choice later.
- Every word with a saved meaning has a card, even when its source or highlight is gone. Deleting the word file removes the saved word.
- Cards with a sentence that still needs a meaning are marked "Da decidere".

**Differs from the plan in `docs/data-model.md`:** a file is created only when you choose a meaning, so a wrong lookup does not leave a file with the wrong name. The document is updated with this plan.

Not in this change: the queue and suggestions (Issue #89 Spec: queue for new senses, Issue #62 Spec: sense-selection), the full word file with sense ids, forms, origin and other senses (Issue #35 Spec: word-note-generation), and block ids outside paragraphs (Issue #57 Spec: block ids for highlights in lists, quotes and tables).

## Capabilities

### New Capabilities

- `word-files`: choosing a meaning for a sentence, and saving it in and reading it from a file for each word in the vault.

### Modified Capabilities

- `word-card`: every word with a saved meaning has a card, cards follow the word you chose, and are marked while a sentence has no meaning.
- `word-detail`: a sentence whose source is gone does not offer to open it, and "Significati" shows your chosen meanings with their sentences, then the sentences still to decide, then the dictionary's definitions.

## Impact

- New code in `Radica/Radica/` that reads, writes and matches word files, with unit tests.
- `WordCards`, `CardsModel`, `Word`, `WordCardView`, `WordDetailView`, `ContentView` and the source screen.
- Radica writes to a second folder in the vault, `words/`. `sources` is written as before.
- Built after Issue #101 Verb forms can be looked up as nouns, such as diede, which changes the lookup and the source screen.
- `README.md` and `docs/data-model.md`. No new dependency.
