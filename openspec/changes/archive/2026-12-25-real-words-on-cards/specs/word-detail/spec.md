## MODIFIED Requirements

### Requirement: Panel content
The panel SHALL show the lemma, pronunciation when known and part of speech above tabs named "Significati", "Forme" and "Origine". It SHALL open on "Significati". A tab with nothing to show SHALL be omitted.

#### Scenario: Switch tabs
- **WHEN** the user selects "Forme"
- **THEN** the forms are shown and the lemma stays visible

#### Scenario: Word without forms
- **WHEN** the panel of an adverb with no other forms is open
- **THEN** there is no "Forme" tab

### Requirement: Tab content
"Significati" SHALL show the user's sentences under "Le tue frasi", each with the highlighted text in italics, then the first sense as "Senso 1", then any other senses, folded, under "Altri significati" with their number. A sentence SHALL NOT be shown as belonging to a sense. "Origine" SHALL show the origin. For a word without a definition, the panel SHALL say the dictionary does not have it and show the sentences.

#### Scenario: Other senses
- **WHEN** the panel of a word with three senses opens
- **THEN** the first is shown and the other two are folded under "Altri significati (2)" until tapped

#### Scenario: Word highlighted twice
- **WHEN** a word is highlighted in two sentences
- **THEN** both appear under "Le tue frasi"

#### Scenario: Same sentence in two sources
- **WHEN** two sources hold the same sentence with the same highlighted word
- **THEN** the sentence appears once for each, and each opens its own source

#### Scenario: Nothing looks tappable that is not
- **WHEN** sentences are shown
- **THEN** no word in them is underlined or styled as a button or tag

## ADDED Requirements

### Requirement: Open a sentence's source
Each of the user's sentences SHALL offer to open its source in Obsidian, at the highlight's paragraph when Obsidian can.

#### Scenario: Open
- **WHEN** the user taps "Apri la fonte" under a sentence and Obsidian is installed
- **THEN** Obsidian opens that source

#### Scenario: Obsidian cannot be opened
- **WHEN** Obsidian cannot be opened
- **THEN** the panel says so

### Requirement: Verb forms in two levels
For a verb, "Forme" SHALL show the auxiliary when known, the present tense and the past participle, and SHALL offer "Tutte le forme", which shows every form the dictionary has for the verb.

#### Scenario: All forms
- **WHEN** the user taps "Tutte le forme"
- **THEN** present, imperfect, gerund and both participles are shown, and the user can go back

### Requirement: Noun and adjective forms in a table
For a noun or adjective, "Forme" SHALL show its forms in a table by number and, when the dictionary gives it, gender.

#### Scenario: Four forms
- **WHEN** the panel of a noun with masculine and feminine, singular and plural forms is open on "Forme"
- **THEN** the four forms are shown in rows for gender and columns for number
