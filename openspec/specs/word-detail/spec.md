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
The panel SHALL show the lemma, pronunciation when known, part of speech and Italian definition above three tabs named "Esempi", "Forme" and "Parole e origine". It SHALL open on "Esempi". A tab with nothing to show SHALL be omitted.

#### Scenario: Switch tabs
- **WHEN** the user selects "Forme"
- **THEN** the forms are shown and the definition stays visible

#### Scenario: Word without forms
- **WHEN** the panel of an adverb with no other forms is open
- **THEN** there is no "Forme" tab

### Requirement: Tab content
"Esempi" SHALL show example sentences with the word, in the form used, set in italics. "Forme" SHALL show labeled forms. "Parole e origine" SHALL show synonyms as a line of plain text, and the origin.

#### Scenario: Nothing looks tappable that is not
- **WHEN** examples and synonyms are shown
- **THEN** no word in them is underlined or styled as a button or tag

### Requirement: Panel stays readable
The panel MUST NOT clip content. Content that does not fit SHALL be reachable by scrolling, and text SHALL follow the user's preferred text size.

#### Scenario: Long verb forms at the largest text size
- **WHEN** a verb's forms are shown at the largest accessibility text size
- **THEN** all of them can be read by scrolling
