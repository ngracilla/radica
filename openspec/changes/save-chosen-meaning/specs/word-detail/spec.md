## MODIFIED Requirements

### Requirement: Tab content
"Significati" SHALL show, in this order: each chosen meaning with the sentences saved under it; the sentences without a meaning, under "Da decidere", each offering "Scegli il significato"; and the dictionary's definitions that have not been chosen, under "Dal dizionario". When no meaning has been chosen, the first dictionary definition SHALL be visible and the others folded with their number; otherwise all of them SHALL be folded. Sentences SHALL show the highlighted text in italics. A sentence SHALL be shown as belonging to a meaning only when the user chose it, and SHALL then offer to change it. "Origine" SHALL show the origin. For a word without a definition, the panel SHALL say the dictionary does not have it and show the sentences.

#### Scenario: Other senses
- **WHEN** the panel of a word with three definitions and no chosen meaning opens
- **THEN** its sentences are under "Da decidere", the first definition is shown under "Dal dizionario" and the other two are folded

#### Scenario: Meaning chosen
- **WHEN** the panel of a word with a chosen meaning opens
- **THEN** the chosen meaning is shown first with its sentence under it, and the other definitions are folded

#### Scenario: Word highlighted twice
- **WHEN** a word is highlighted in two sentences and one has a meaning
- **THEN** one sentence is under its meaning and the other is under "Da decidere"

#### Scenario: Same sentence in two sources
- **WHEN** two sources hold the same sentence with the same highlighted word
- **THEN** the sentence appears once for each, and each opens its own source

#### Scenario: Nothing looks tappable that is not
- **WHEN** sentences are shown
- **THEN** no word in them is underlined or styled as a button or tag

### Requirement: Open a sentence's source
Each of the user's sentences SHALL offer to open its source in Obsidian, at the highlight's paragraph when Obsidian can. A sentence whose source is no longer in the vault SHALL be shown without that offer.

#### Scenario: Open
- **WHEN** the user taps "Apri la fonte" under a sentence and Obsidian is installed
- **THEN** Obsidian opens that source

#### Scenario: Obsidian cannot be opened
- **WHEN** Obsidian cannot be opened
- **THEN** the panel says so

#### Scenario: Source deleted
- **WHEN** the source of a saved sentence has been deleted
- **THEN** the sentence is shown under its meaning without "Apri la fonte"
