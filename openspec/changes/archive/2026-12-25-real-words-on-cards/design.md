## Context

`SourcesModel` scans `sources` and processes quiet notes, and is created by the vault sheet. `WordDataModel` looks up the highlights of one source, and builds a `Word` only when there is a definition. `ContentView` shows `Word.samples`. The screens come from the "Radica word screen mockups" design, without the parts listed as out of scope in proposal.md.

## Goals / Non-Goals

**Goals:** real words on the cards with little new machinery; the grouping and table layout testable without views.

**Non-Goals:** saving word data, caching lookups between launches, changing how processing writes notes, changing the card's look.

## Decisions

- **One `SourcesModel`, owned by `ContentView`** and passed to the vault sheet. Two scanners could process the same note at the same time.
- **A pure function builds the cards** from the sources and the lookup results. It groups by dictionary lemma and kind (by normalized text when there is no definition), orders by the source's modification date, then path, then position in the note, and drops a repeated sentence only when its text, highlighted words, note and block are all the same, so that every source stays reachable. Unit tests cover it directly.
- **Card identity is that group key**, so the card in view stays in view when the list is rebuilt.
- **`Word` covers every card.** It gains a status (found, unconfirmed, not found), and sentences that carry their note path and block id. The definition may be absent. `synonyms` is removed, since nothing shows it (Issue #76 Spec: synonyms and more examples).
- **Keep the previous cards while looking up again.** `WordDataModel` currently drops its results when a new load starts, which would blank the screen on every return to the app.
- **Form tables are built from the existing form labels** by a pure function, not by changing the dictionary file.
- **Sample words stay for previews and tests.** A debug-only launch argument shows them, and another opens a folder path as the vault, so screens can be checked in the Simulator without the folder picker.
- **Language:** the panel is in Italian, as in the mockups. Messages that tell the user what to do are in English, as in the vault sheet.

## Risks / Trade-offs

- [The first sense is often not the one meant] → sentences are shown apart from senses; Issue #62 Spec: sense-selection comes later.
- [Looking up every highlight at launch may be slow with many sources] → lookups run in the background; measure on the iPhone before adding a cache.
- [Processing now runs at launch] → the same quiet period and overwrite protection apply.
- [The order changes when a source is edited] → accepted: recently touched pages are the ones being read.
- [Without saved files the user cannot correct or dismiss a word] → word files are the next change.
