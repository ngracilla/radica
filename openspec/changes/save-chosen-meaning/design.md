## Context

`WordCards.build` turns sources and lookup results into cards each time the sources change, and nothing is saved. `Enrichment.candidates` already holds the other entries a form could lead to. `VaultFiles.replace` writes only if the text is still what was read, and `VaultFiles.create` never replaces a file. A highlight has a block id only in a plain paragraph, and only after the quiet period.

## Goals / Non-Goals

**Goals:** a file a person can read and edit; choices that survive edits in Obsidian; all parsing, matching and editing in pure functions tested without views.

**Non-Goals:** a layout that is ready for review; conflict handling between devices beyond what iCloud does; a store or cache beside the files.

## Decisions

### The file

```markdown
---
radica_schema: word-schema-1
radica_word_id: k3x9fa2m
lemma: aggiornare
part_of_speech: verb
auxiliary:
  - avere
---
> [!abstract]+ Esempi
> ### Senso 1
> Rendere qualcosa attuale, con le novità.
>
> - "Devo **aggiornare** il telefono stasera." [[sources/Esempi di prova#^e2bbbb|Esempi di prova]]
```

- **The Esempi box of the full layout, from the start.** Meanings are in the callout box that `docs/data-model.md` plans, so Issue #35 Spec: word-note-generation can add the other boxes and the sense ids to existing files instead of moving their text. `radica_schema` is plain text, because there is no schema file to link to yet.
- **Reading rule.** A `###` heading starting with "Senso" opens a meaning, up to the next heading or the end of the box. Its definition is the first paragraph under it. Its sentences are the list items that link to a source. Everything else is ignored and kept. An edit by hand can lose the `>` at the start of a line, so meanings are read with or without it, and a line Radica adds starts the same way as the lines around it. Text that Radica writes is put on one line, and escaped where Markdown would read it differently, so that it reads back the same.
- **A file is Radica's when it has `radica_word_id`.** Others in `words` are left alone.
- **A word is found by `lemma` and `part_of_speech`,** not by file name, so renaming a file is safe. The name is the lemma, with characters that file names or links do not allow replaced; when it is taken, the Italian abbreviation is added, as in `potere (s.).md`, then a number.
- **Links use the path from the vault's top,** so two pages with the same name stay apart. Obsidian updates them when a page is renamed.

### Matching a highlight to its saved sentence

A saved line and a highlight can match only when the page and the bold text are the same. Each line matches one highlight at most, and each highlight one line at most.

1. **The line has a block id that is still on the page:** only highlights in that block can match. The same sentence with the bold text in the same position comes first. If the sentence was edited, the match counts when one line and one highlight are left in the block.
2. **The line has no block id, or its id is gone from the page:** the same sentence with the bold text in the same position. If the page has that sentence more than once, the lines take the highlights in page order. The sentences are identical, so the count of undecided ones is right even if the place is not.

So the same sentence in two paragraphs with block ids needs two choices. Using `HighlightIdentity` alone was rejected: it does not exist for new highlights or for lists.

### Building the cards

`WordCards.build` also takes the word files. The cards are never saved: they are rebuilt on each scan from the highlights, the word files and the dictionary. Every file with a meaning makes a card, and highlights without a choice add the rest. Words with no highlight left come last, the most recently changed file first. A matched highlight takes its card's key from the file's lemma and part of speech; the key format does not change, so the card in view stays in view. Forms and origin still come from the dictionary: from the highlight's own lookup when it is the same word, otherwise looked up by lemma and part of speech, using the plain verb for a reflexive one without its own entry. A card made from a file does not need the dictionary, so it is shown without forms and origin when the dictionary is missing.

A saved sentence offers its source only when the linked page exists in the vault. Without that check, Obsidian would make a new empty note. Changing the choice of a sentence whose highlight is gone uses the sentence and the bold text in the file for the lookup.

### Saving

- **Edits are functions from text to text,** applied to the file as it is on disk and written with `VaultFiles.replace`. If the file changed in between, the edit is applied again to the new text, up to three times, and then reported as not saved.
- **Moving to another word writes the new file first,** then removes the line from the old one. If the second step fails, the sentence is in both files and is shown on both cards; the app says so. Nothing is lost.
- **An emptied definition is removed only when its text is exactly one of the dictionary's definitions of that word** and nothing else is written under it. Any rewritten text differs, so it is kept. No record of where a definition came from is needed: the text removed is always one the dictionary still offers.
- **After saving, or failing to save, the word files are read again** and the cards rebuilt from them, so the screen shows only what is on disk.
- **Word files are read in the same scan as the sources,** with the existing download check. A flag says whether all of them have been read. A vault without `words` counts as read.

### Screens

- "Scegli il significato" pushes a screen inside the panel: the sentence at the top, the meanings already chosen for the word, its dictionary definitions, the other entries under "Un'altra parola", then fields for a typed dictionary form and an own definition. One tap on a definition saves and goes back.
- A choice that moves the sentence off the card closes the panel and brings the other word's card into view.
- The source screen opens the word from the shared card list instead of building its own, so both show the same choices.
- Panel text is in Italian, as now.

## Risks / Trade-offs

- [A sentence edited in a list, or edited in both text and block, no longer matches] → the edited sentence is undecided, and the saved one stays under its meaning. Issue #57 Spec: block ids for highlights in lists, quotes and tables removes most of these.
- [The user corrects `lemma` in a file, and later highlights still lead to the old form] → they are undecided on the old form's card, and the user can type the corrected form.
- [Radica changes the layout for the full word file later] → the schema name and word id let it find and convert these files.
- [Sentences from pages are copied into `words`] → same vault, as already planned in `docs/data-model.md`.
- [A saved word can be removed only by deleting its file in Obsidian, and comes back undecided while it is still highlighted] → accepted for the first version.
