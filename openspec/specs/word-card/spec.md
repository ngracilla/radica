# word-card Specification

## Purpose

Presents one Italian word at a time as a calm, readable card, so the user can take in the word, try to recall its meaning, and move on to the next.

## Requirements

### Requirement: Card content
Each card SHALL show one word: its lemma in lowercase (except where Italian spelling requires capitals), its part of speech as an Italian abbreviation, its pronunciation in IPA when known, and its definition in Italian. A noun's card SHALL also show its grammatical gender.

#### Scenario: Complete word
- **WHEN** the card for a noun with a pronunciation is shown
- **THEN** the lemma, IPA pronunciation, and the part of speech with gender followed by the Italian definition are all visible

#### Scenario: No pronunciation
- **WHEN** the card for a word without a pronunciation is shown
- **THEN** the other content is shown with no placeholder or empty space for the pronunciation

### Requirement: Card layout
The card's content SHALL be left-aligned in two groups: the lemma with its pronunciation below it near the top of the screen, and the part of speech with the definition below it near the bottom.

#### Scenario: Reading order
- **WHEN** the card for an adjective with a pronunciation is shown
- **THEN** the lemma and pronunciation are near the top, and "agg." and the definition are near the bottom, all sharing one left edge

### Requirement: Card appearance
The card SHALL fill the screen with a deep green-black background and off-white text, whatever the system appearance. The pronunciation and part of speech SHALL be in a muted green that stays clearly legible. The lemma SHALL be the most prominent element, except that a very long lemma at a very large text size MAY appear smaller than the text around it, because it stays on one line. The lemma and definition SHALL be set in the Instrument Serif typeface, and the pronunciation and part of speech in the system sans-serif.

#### Scenario: Light system appearance
- **WHEN** the device uses the light appearance
- **THEN** the card is still green-black with off-white text

#### Scenario: Typeface
- **WHEN** a card is shown
- **THEN** the lemma and definition appear in Instrument Serif, not a system fallback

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

### Requirement: Sample words
Until a real word source exists, the app SHALL provide 5 to 10 built-in Italian words, including nouns of both genders, a verb, an adjective, a long word and a word without a pronunciation. The words SHALL be available offline.

#### Scenario: First launch offline
- **WHEN** the app is launched with no network connection
- **THEN** the first sample word's card is shown and the others can be reached by swiping
