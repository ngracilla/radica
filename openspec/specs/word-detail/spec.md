# word-detail Specification

## Purpose

Shows everything known about one word, on request, so the user can first try to remember its meaning and then check it.

## Requirements

### Requirement: Open and close the panel
The user SHALL be able to open the current word's panel from its card by tapping it, or by swiping up when the card fits the screen. The panel SHALL close with a close button or a swipe down, returning to the same card.

#### Scenario: Open and close
- **WHEN** the user taps a card and then presses the close button
- **THEN** that word's panel appears and then the same card returns

#### Scenario: Swipe
- **WHEN** the user swipes up on a card that fits the screen and then swipes the panel down
- **THEN** the panel opens and then closes

### Requirement: Panel content
The panel SHALL show the lemma, pronunciation when known and part of speech above tabs named "Significati", "Forme" and "Origine". It SHALL open on "Significati". A tab with nothing to show SHALL be omitted.

#### Scenario: Switch tabs
- **WHEN** the user selects "Forme"
- **THEN** the forms are shown and the lemma stays visible

#### Scenario: Word without forms
- **WHEN** the panel of an adverb with no other forms is open
- **THEN** there is no "Forme" tab

### Requirement: Tab content
"Significati" SHALL show, in this order: each chosen meaning with the sentences saved under it; the sentences without a meaning, under "Da decidere", each offering "Scegli il significato"; and the dictionary's definitions that have not been chosen, under "Dal dizionario", numbered from 1 in the dictionary's order when there is more than one. When no meaning has been chosen, the first dictionary definition SHALL be visible and the others folded with their number; otherwise all of them SHALL be folded. Sentences SHALL show the highlighted text in italics. A sentence SHALL be shown as belonging to a meaning only when the user chose it, and SHALL then offer to change it. "Origine" SHALL show the origin. For a word without a definition, the panel SHALL say the dictionary does not have it and show the sentences.

#### Scenario: Other senses
- **WHEN** the panel of a word with three definitions and no chosen meaning opens
- **THEN** its sentences are under "Da decidere", the first definition is shown under "Dal dizionario" with the number 1, and the other two are folded and numbered 2 and 3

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

### Requirement: Panel stays readable
The panel MUST NOT clip content. Content that does not fit SHALL be reachable by scrolling, and text SHALL follow the user's preferred text size.

#### Scenario: Long verb forms at the largest text size
- **WHEN** a verb's forms are shown at the largest accessibility text size
- **THEN** all of them can be read by scrolling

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

### Requirement: Verb forms in two levels
For a verb, "Forme" SHALL show the auxiliary when known, the present tense and the past participle, and SHALL offer "Tutte le forme", which shows every form the dictionary has for the verb.

#### Scenario: All forms
- **WHEN** the user taps "Tutte le forme"
- **THEN** present, imperfect, gerund and both participles are shown, and the user can go back

### Requirement: Adjective forms in a table
For an adjective, "Forme" SHALL show its forms in a table by number and, when the dictionary gives it, gender.

#### Scenario: Four forms
- **WHEN** the panel of an adjective with masculine and feminine, singular and plural forms is open on "Forme"
- **THEN** the four forms are shown in rows for gender and columns for number

### Requirement: Root word in the panel
The panel of a word with a recorded root SHALL show the root word under the lemma. The root's definitions that have not been chosen SHALL be shown in place of the word's own dictionary definitions, with the root named above them. The front of the card SHALL NOT show the root.

#### Scenario: Word with a root
- **WHEN** the panel of *corpicino* opens and its root is *corpo*
- **THEN** the title is *corpicino*, "da corpo" is under it, the chosen meaning is shown with its sentence, and the other definitions of *corpo* are folded under "Dal dizionario: corpo"

#### Scenario: Word without a root
- **WHEN** the panel of a word without a recorded root opens
- **THEN** no root is mentioned

### Requirement: Noun forms on one line
For a noun, "Forme" SHALL show the singular and the plural of a gender on one line, separated by a comma, without a table or headings. The line SHALL start at the left edge of the panel's content, and SHALL wrap rather than be cut off at large text sizes. A noun with masculine and feminine forms, or with both genders in the dictionary, SHALL have one line for each gender, the masculine first. When the dictionary gives several plurals for a gender, they SHALL all be shown, separated by a slash.

When the dictionary gives only one of the two forms for a gender, that form SHALL be shown alone, and the app SHALL NOT make up the other. When the dictionary marks the plural as invariable, the word itself SHALL be shown as the plural, and the marker SHALL NOT be shown.

#### Scenario: One gender
- **WHEN** the panel of *radice* is open on "Forme"
- **THEN** it shows "la radice, le radici"

#### Scenario: Masculine and feminine forms
- **WHEN** the panel of *gatto* is open on "Forme"
- **THEN** it shows "il gatto, i gatti" and, on the next line, "la gatta, le gatte"

#### Scenario: Both genders in the dictionary
- **WHEN** the panel of *cantante* is open on "Forme"
- **THEN** it shows "il cantante, i cantanti" and, on the next line, "la cantante, le cantanti"

#### Scenario: Missing form
- **WHEN** the dictionary gives *signori* and *signora* for *signore*, but no feminine plural
- **THEN** the panel shows "il signore, i signori" and, on the next line, "la signora"

#### Scenario: Invariable noun
- **WHEN** the dictionary gives *inv* as the plural of *swahili*, and no gender
- **THEN** the panel shows "swahili, swahili"

#### Scenario: Two plurals
- **WHEN** the dictionary gives *ossa* and *ossi* as plurals of *osso*
- **THEN** the panel shows "l'osso, le ossa / gli ossi"

### Requirement: Articles of noun forms
Each noun form whose gender is known SHALL be shown with the definite article that fits its gender, its number and its spelling. When the dictionary gives no gender for a form or its noun, the form SHALL be shown without an article, and the app SHALL NOT guess the gender from the ending. The plural in *-a* of a masculine noun in *-o* SHALL have the article *le*.

#### Scenario: Spelling
- **WHEN** the forms of *studente*, *amico*, *isola* and *iena* are shown
- **THEN** they begin with "lo studente, gli studenti", "l'amico, gli amici", "l'isola, le isole" and "la iena, le iene"

#### Scenario: No gender
- **WHEN** the dictionary gives *bottiglia* a plural but no gender
- **THEN** the panel shows "bottiglia, bottiglie"

#### Scenario: Plural that changes gender
- **WHEN** the forms of *uovo* are shown
- **THEN** the panel shows "l'uovo, le uova"
