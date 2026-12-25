## ADDED Requirements

### Requirement: Cards show the user's highlighted words
The app SHALL show a card for each word highlighted in the notes in the vault's `sources` folder. Highlights that lead to the same dictionary word with the same part of speech SHALL share one card. Words from the most recently changed sources SHALL come first. The words SHALL be available offline for notes that are on the device.

#### Scenario: Two forms of one verb
- **WHEN** "aggiorno" is highlighted in one source and "aggiornare" in another
- **THEN** there is one card for "aggiornare"

#### Scenario: Same spelling, different part of speech
- **WHEN** highlights lead to a verb and to a noun with the same lemma
- **THEN** there are two cards

#### Scenario: New highlight
- **WHEN** a word is highlighted in Obsidian and the user returns to the app
- **THEN** its card appears, and the card that was in view stays in view

### Requirement: Words without a definition have a card
A highlight that is a phrase the dictionary does not list, or that the dictionary cannot find, SHALL have a card showing its text.

#### Scenario: Unlisted phrase
- **WHEN** a highlighted phrase is not in the dictionary
- **THEN** there is a card with the phrase, and its panel says the dictionary does not have it

### Requirement: The screen explains why there are no cards
When there are no cards, the app SHALL say why and what to do: no vault is chosen or it cannot be opened, the vault has no `sources` folder, the sources have no highlights, notes are still downloading, notes could not be read, or the app has no dictionary. While words are being looked up for the first time, the app SHALL show that it is working.

#### Scenario: First launch
- **WHEN** no vault has been chosen
- **THEN** the screen says to choose the Obsidian vault and offers to do it

#### Scenario: No highlights
- **WHEN** the vault's sources have no highlights
- **THEN** the screen says to highlight a word in a page saved to `sources`

#### Scenario: Notes cannot be read
- **WHEN** there are no cards and a note in `sources` could not be read
- **THEN** the screen says the note could not be read, and does not say to add highlights

#### Scenario: Vault forgotten
- **WHEN** the user forgets the vault
- **THEN** the cards are gone and the screen says to choose a vault

## REMOVED Requirements

### Requirement: Sample words
**Reason**: There is now a real word source.
**Migration**: Choose the vault; highlighted words appear as cards.
