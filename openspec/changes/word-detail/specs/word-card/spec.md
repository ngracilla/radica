## MODIFIED Requirements

### Requirement: Card content
Each card SHALL show one word: its lemma in lowercase (except where Italian spelling requires capitals), its part of speech as an Italian abbreviation and its pronunciation in IPA when known. A noun's card SHALL also show its grammatical gender. The card SHALL NOT show the definition, and SHALL hint that it can be opened.

#### Scenario: Complete word
- **WHEN** the card for a noun with a pronunciation is shown
- **THEN** the lemma, IPA pronunciation and part of speech with gender are visible, and the definition is not

#### Scenario: No pronunciation
- **WHEN** the card for a word without a pronunciation is shown
- **THEN** the other content is shown with no placeholder or empty space for the pronunciation

### Requirement: Card layout
The card's content SHALL be left-aligned, with the lemma, pronunciation and part of speech near the top of the screen, and the hint "Scorri su per la definizione" near the bottom.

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
