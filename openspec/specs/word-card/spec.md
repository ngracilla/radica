# word-card Specification

## Purpose

Presents one Italian word at a time as a calm, readable card, so the user can take in the word, try to recall its meaning, and move on to the next.

## Requirements

### Requirement: Card content
Each card SHALL show one word: its lemma in lowercase (except where Italian spelling requires capitals), its part of speech as an Italian abbreviation and its pronunciation in IPA when known. A noun's card SHALL also show its grammatical gender. The card SHALL NOT show the definition, and SHALL hint that it can be opened. While any of the word's sentences has no chosen meaning, the card SHALL be marked "Da decidere".

#### Scenario: Complete word
- **WHEN** the card for a noun with a pronunciation is shown
- **THEN** the lemma, IPA pronunciation and part of speech with gender are visible, and the definition is not

#### Scenario: No pronunciation
- **WHEN** the card for a word without a pronunciation is shown
- **THEN** the other content is shown with no placeholder or empty space for the pronunciation

#### Scenario: Undecided word
- **WHEN** a word has a chosen meaning for one sentence and none for another
- **THEN** its card is marked "Da decidere"

#### Scenario: Decided word
- **WHEN** every sentence of a word has a chosen meaning
- **THEN** its card has no mark

### Requirement: Card layout
The card's content SHALL be left-aligned, with the lemma, pronunciation and part of speech near the top of the screen, and the hint "Tocca per la definizione" near the bottom.

#### Scenario: Reading order
- **WHEN** the card for an adjective with a pronunciation is shown
- **THEN** the lemma, pronunciation and "agg." are near the top and the hint is near the bottom

### Requirement: Card appearance
The card SHALL fill the screen with a deep green-black background and off-white text, whatever the system appearance. The pronunciation and part of speech SHALL be in a muted green that stays clearly legible. The lemma SHALL be the most prominent element, except that a very long lemma at a very large text size MAY appear smaller than the text around it, because it stays on one line. The lemma SHALL be set in the Instrument Serif typeface, as SHALL the definition and examples in the word panel; the pronunciation and part of speech SHALL be in the system sans-serif.

#### Scenario: Light system appearance
- **WHEN** the device uses the light appearance
- **THEN** the card is still green-black with off-white text

#### Scenario: Typeface
- **WHEN** a card is shown
- **THEN** the lemma appears in Instrument Serif, not a system fallback

### Requirement: Content stays readable
The card MUST NOT truncate or clip its content. A long lemma SHALL stay whole on one line by shrinking, and content that exceeds the screen height SHALL be reachable by scrolling. Text SHALL follow the user's preferred text size.

#### Scenario: Long lemma
- **WHEN** the card for the longest sample word is shown
- **THEN** the whole lemma is visible on one line

#### Scenario: Largest text size
- **WHEN** the largest accessibility text size is set
- **THEN** text is larger and all of it can be read, scrolling if needed

### Requirement: Move between words
The user SHALL be able to swipe horizontally to the next and previous word. Exactly one card SHALL be in view when the swipe settles, and swiping SHALL stop at the first and last words.

#### Scenario: Next and previous
- **WHEN** the user swipes left on the first card and then swipes right
- **THEN** the second card appears and then the first returns

#### Scenario: End of the set
- **WHEN** the user swipes left on the last card
- **THEN** the last card stays in view

### Requirement: Cards show the decided words
The app SHALL show a card for each word whose file in `words` holds a chosen meaning, whether or not it is still highlighted, and for no other word. A highlight with a chosen meaning SHALL be on the card of the word it was saved under; any other highlight SHALL belong to the word it was looked up as, and SHALL be shown in that word's panel. Highlights that lead to the same dictionary word with the same part of speech SHALL belong to one word. Words from the most recently changed sources SHALL come first, and words that are no longer highlighted SHALL come last. The words SHALL be available offline for notes that are on the device.

#### Scenario: Two forms of one verb
- **WHEN** "aggiorno" is highlighted in one source and "aggiornare" in another, and a meaning is chosen for one of them
- **THEN** there is one card for "aggiornare", and its panel shows both sentences

#### Scenario: Same spelling, different part of speech
- **WHEN** a verb and a noun with the same lemma each have a chosen meaning
- **THEN** there are two cards

#### Scenario: New highlight
- **WHEN** a word is highlighted in Obsidian and the user returns to the app
- **THEN** it has no card until a meaning is chosen, and the card that was in view stays in view

#### Scenario: First meaning chosen
- **WHEN** the user chooses the first meaning for a word
- **THEN** the word has a card

#### Scenario: Word corrected
- **WHEN** the user saves the only sentence of a word under another word, and the first word has no meaning left in a file
- **THEN** the first word has no card, and the other word's card is in view when the user is back at the cards

#### Scenario: Source deleted
- **WHEN** a word has a chosen meaning and its source is deleted from `sources`
- **THEN** the word still has its card, with the meaning and sentence from its file

#### Scenario: No sources
- **WHEN** the vault has word files with meanings and no `sources` folder
- **THEN** the cards for those words are shown

#### Scenario: Word file deleted, word still highlighted
- **WHEN** the user deletes a word's file in Obsidian and its highlight is still in `sources`
- **THEN** the word has no card, and needs a meaning again

#### Scenario: Word file deleted, highlight gone
- **WHEN** the user deletes a word's file and nothing in `sources` highlights it
- **THEN** the word has no card

### Requirement: Words without a definition can have a card
A highlight that is a phrase the dictionary does not list, or that the dictionary cannot find, SHALL have a card showing its text once the user has written a meaning for it.

#### Scenario: Unlisted phrase
- **WHEN** a highlighted phrase is not in the dictionary and the user writes a meaning for it
- **THEN** there is a card with the phrase, and its panel shows the meaning and says the dictionary does not have it

### Requirement: The screen explains why there are no cards
When there are no cards, the app SHALL say why and what to do: no vault is chosen or it cannot be opened, the vault has no `sources` folder, the sources have no highlights, the highlighted words still need a meaning, notes are still downloading, notes could not be read, or the app has no dictionary. While words are being looked up for the first time, the app SHALL show that it is working.

#### Scenario: First launch
- **WHEN** no vault has been chosen
- **THEN** the screen says to choose the Obsidian vault and offers to do it

#### Scenario: No highlights
- **WHEN** the vault's sources have no highlights
- **THEN** the screen says to highlight a word in a page saved to `sources`

#### Scenario: Words waiting for a meaning
- **WHEN** no word has a chosen meaning and some highlighted words need one
- **THEN** the screen says how many words need a meaning and offers to open the vault screen, where they are listed

#### Scenario: Notes cannot be read
- **WHEN** there are no cards and a note in `sources` could not be read
- **THEN** the screen says the note could not be read, and does not say to add highlights

#### Scenario: Vault forgotten
- **WHEN** the user forgets the vault
- **THEN** the cards are gone and the screen says to choose a vault
