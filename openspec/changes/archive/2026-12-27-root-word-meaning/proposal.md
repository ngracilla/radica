## Why

The dictionary does not have some words that were read, but has the word they come from: *corpicino* comes from *corpo*. Entering *corpo* today moves the sentence to a card for *corpo*, which is not the word that was read, and leaves the other *corpicino* sentences behind. (Issue #115 Spec: use a root word's meaning for a word the dictionary does not have)

## What Changes

- For a word the dictionary does not have, the user can enter its root word and choose one of the root's definitions. The meaning is saved for the word that was read, so the card is *corpicino*.
- The word file records the root word in a new property, `root`, which the user may correct.
- The word panel shows the root word under the title.
- Every other sentence with that word offers the root's definitions without entering it again. The user still chooses the meaning of each.
- The prompt says what entering a word does. Moving the sentence to the entered word stays possible as a second choice, for a word that was looked up wrongly, such as *pento* for *pentirsi*.

Nothing changes for a word the dictionary has: entering another word corrects it, as now.

Not in this change: finding the root word automatically, and moving sentences that were already saved under a root word.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `word-files`: a meaning can come from a root word, and the file records that word.
- `word-detail`: the panel shows the root word.

## Impact

- `WordName`, `WordFileLayout`, `WordFileStore`, `WordFilesModel`, `MeaningOptions`, `ChooseMeaningView`, `Word`, `WordCards` and `WordDetailView`.
- Word files get one new optional property. Existing files stay valid.
- `README.md` and `docs/data-model.md`.
- No new dependency, and no change to the dictionary.
