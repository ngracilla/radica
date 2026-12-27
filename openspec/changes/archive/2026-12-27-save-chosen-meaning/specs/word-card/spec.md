## MODIFIED Requirements

### Requirement: Card content
Each card SHALL show one word: its lemma in lowercase (except where Italian spelling requires capitals), its part of speech as an Italian abbreviation and its pronunciation in IPA when known. A noun's card SHALL also show its grammatical gender. The card SHALL NOT show the definition, and SHALL hint that it can be opened. While any of the word's sentences has no chosen meaning, the card SHALL be marked "Da decidere".

#### Scenario: Complete word
- **WHEN** the card for a noun with a pronunciation is shown
- **THEN** the lemma, IPA pronunciation and part of speech with gender are visible, and the definition is not

#### Scenario: No pronunciation
- **WHEN** the card for a word without a pronunciation is shown
- **THEN** the other content is shown with no placeholder or empty space for the pronunciation

#### Scenario: Undecided word
- **WHEN** a word has a sentence without a chosen meaning
- **THEN** its card is marked "Da decidere"

#### Scenario: Decided word
- **WHEN** every sentence of a word has a chosen meaning
- **THEN** its card has no mark

### Requirement: Cards show the user's highlighted words
The app SHALL show a card for each word whose file in `words` holds a chosen meaning, whether or not it is still highlighted, and for each word highlighted in the notes in the vault's `sources` folder. A highlight with a chosen meaning SHALL be on the card of the word it was saved under; any other highlight SHALL be on the card of the word it was looked up as. Highlights that lead to the same dictionary word with the same part of speech SHALL share one card. Words from the most recently changed sources SHALL come first, and words that are no longer highlighted SHALL come last. The words SHALL be available offline for notes that are on the device.

#### Scenario: Two forms of one verb
- **WHEN** "aggiorno" is highlighted in one source and "aggiornare" in another
- **THEN** there is one card for "aggiornare"

#### Scenario: Same spelling, different part of speech
- **WHEN** highlights lead to a verb and to a noun with the same lemma
- **THEN** there are two cards

#### Scenario: New highlight
- **WHEN** a word is highlighted in Obsidian and the user returns to the app
- **THEN** its card appears, and the card that was in view stays in view

#### Scenario: Word corrected
- **WHEN** the user saves the only sentence of a card under another word, and the first word has no meaning left in a file
- **THEN** the first card is gone and the other word's card is in view

#### Scenario: Source deleted
- **WHEN** a word has a chosen meaning and its source is deleted from `sources`
- **THEN** the word still has its card, with the meaning and sentence from its file

#### Scenario: No sources
- **WHEN** the vault has word files with meanings and no `sources` folder
- **THEN** the cards for those words are shown

#### Scenario: Word file deleted, word still highlighted
- **WHEN** the user deletes a word's file in Obsidian and its highlight is still in `sources`
- **THEN** the word has a card marked "Da decidere"

#### Scenario: Word file deleted, highlight gone
- **WHEN** the user deletes a word's file and nothing in `sources` highlights it
- **THEN** the word has no card
