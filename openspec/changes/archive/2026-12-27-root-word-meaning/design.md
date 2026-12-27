## Context

A highlight the dictionary does not have gets a `WordName` without a part of speech, so its key is `unlisted:corpicino`. `ChooseMeaningView` offers the definitions of a typed word, and choosing one saves the sentence under that word's name. Only that sentence moves: the other *corpicino* sentences keep the key `unlisted:corpicino` and stay undecided. A temporary test with the real dictionary showed this with two highlighted sentences; with one, nothing is left behind.

## Goals / Non-Goals

**Goals:** the card is the word that was read; the root word is entered once; the word file stays the only record.

**Non-Goals:** finding the root automatically; the root word's forms and origin on the card; linking to the root word's own file (Issue #95 Link related word files); moving sentences already saved under a root word.

## Decisions

### Keep the word, borrow the definitions

The sentence is saved under the word that was read. Its name does not change and it gets no part of speech, because the part of speech is part of the key: adding one would separate the file from the other highlights of the word. The card therefore shows no abbreviation, as for other words the dictionary does not have.

Moving every *corpicino* sentence to *corpo* was rejected by the developer: *corpo* gives the meaning, but it is not the word that was read.

### A `root` property

`root: corpo` is added after `lemma` when a definition of the root is first chosen. It is a plain property without the `radica_` prefix, so the user may correct it. Radica writes it only when the user picks a definition of an entered word, and then it replaces an earlier root. The other lines of the file stay as they are.

Only the dictionary form is stored, not its part of speech. When the root has several entries, such as a noun and a verb, the definitions of all of them are offered, each under its own heading, as for a typed word now. Storing the root in the app was rejected, because the word file is the only record of choices.

### Which definitions are offered

For a word whose file has a root, the chooser shows the meanings already chosen, then the root's definitions under the root's name. Choosing one saves it under the word that was read. The root's definitions also count as dictionary definitions when a meaning is left without sentences, so an unused one is removed as it is for other words.

### One field, two results

For a word the dictionary does not have, the field's caption is "Non è nel dizionario? Scrivi la parola da cui deriva, e useremo i suoi significati". After a search, a choice above the definitions says which card the sentence is on:

- "Resta su «corpicino»", selected at first
- "Sposta su «corpo»"

Radica cannot tell a root from a correction: *corpicino* and *pento* are both missing from the dictionary. Two separate fields were rejected, because the user would have to know the difference before searching. For a word the dictionary has, the caption and the result stay as they are now, without this choice.

### Showing the root

The panel shows "da *corpo*" under the title. The front of the card does not show it, because the card leaves the meaning to be remembered and the root would give it away.

The definitions of the root that are not chosen are shown under "Dal dizionario: corpo". The panel still says that the dictionary does not have the word.

## Risks / Trade-offs

- [A sentence already saved under *corpo* stays there] → the user deletes its line in `corpo.md`, or the file if it holds nothing else, and chooses again. Moving it automatically was rejected, because Radica cannot know that it was not a correction.
- [The root's meaning can differ from the word's, such as *corpicino*, a small body] → the user can write their own meaning, and can edit the definition in Obsidian.
- [A later dictionary may include the word, with a part of speech, and its highlights then get another key] → already true of every word saved without a part of speech; not changed here.
