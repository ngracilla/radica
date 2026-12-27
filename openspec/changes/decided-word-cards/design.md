## Context

`WordCards.deck` builds one list of words, from word files and highlights, and `CardsModel.words` feeds both the cards and the source screen. `Word.meanings` holds the chosen meanings. `Word.needsDecision` says that a sentence has none, and is false for every word until all word files have been read. The vault screen is a sheet over the cards. Its Notes list comes from `VaultModel.notes`, which nothing else uses.

## Goals / Non-Goals

**Goals:** the cards and both lists come from the same words, so they cannot disagree; which word goes where is decided in plain code that unit tests cover.

**Non-Goals:** changes to the word panel, the screen for choosing, the word files, or how highlights are matched to them; search in the lists.

## Decisions

### Split the words after they are built

The deck keeps every word. Two lists are derived from it: *decided* (has a chosen meaning) and *to decide* (`needsDecision`). The cards and Words use the first, and the vault screen's first list uses the second. A partly decided word is in both without a special case.

Leaving undecided words out of the deck was rejected: the source screen and the panel need them, and a panel opened from the first list must stay open after the choice moves the word to the other list. For the same reason, an open panel finds its word by id in the whole deck, as the source screen does now.

### Order

The first list keeps the deck's order, newest source first, so words from today's reading are at the top. Words is alphabetical, because it is for finding a known word. The cards keep their order.

### The main screen without cards

`CardsState` gets a case for words that need a meaning, with their number. It is checked after the word files' state, since what is undecided is not known before they are read, and before the reasons about sources. The screen has a button that opens the vault screen.

### Knowing when the lists are ready

`CardsModel` records whether a lookup has finished for the open vault. Until then the vault screen shows progress instead of an empty list. When some word files are not read, the first section gives the reason instead of a list.

### The vault screen

- Section titles are in English like the rest of that screen: "Needs a meaning (3)", "Sources", "Words (12)".
- A row shows the lemma and the Italian abbreviation, such as `dare` and `v.`.
- The panel opens as a sheet over the vault screen, as it does from a source.
- When a choice moves the sentence to another word, the panel closes as now. The other word's card is in view once the vault screen is closed.

### Remove the note editor

`VaultNoteView`, `NoteEditing`, `VaultModel.notes`, `refresh` and `createNote` go, with what only they use: `VaultFiles.save`, `copyURL` and `stamp`, and the iCloud conflict versions in `ICloudFiles`. Their tests go too. `VaultFiles.notes`, `create`, `replace` and `settingProperty` stay, because sources and word files use them. Keeping the code unused was rejected: git has it if it is wanted again.

## Risks / Trade-offs

- [After the update, most words lose their card until they are decided] → intended; the main screen or the first list shows where they are.
- [A long list of undecided words pushes Sources and Words far down] → accepted for the MVP, since the order is what was asked for. The list gets shorter as words are decided.
- [Radica no longer saves versions that iCloud set aside in a conflict] → this happened only when a note was opened in the app's editor. iCloud still keeps those versions.
- [While a word file is downloading, no word is listed as needing a meaning] → the screen says why. A meaning cannot be chosen then either.
