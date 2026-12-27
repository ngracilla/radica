# word-lists Specification

## Purpose
Lists the user's words on the vault screen, so the user can find the words that still need a meaning, choose one, and look up any word already decided.

## Requirements

### Requirement: Words that need a meaning are listed first
While a vault is open, the vault screen SHALL list the words that have a highlighted sentence without a chosen meaning, before the sources, with their number. Words from the most recently changed sources SHALL come first. A word SHALL leave the list when all its sentences have a meaning. When no word needs a meaning, the list SHALL NOT be shown.

#### Scenario: New highlight
- **WHEN** a word is highlighted in a source and has no chosen meaning
- **THEN** it is in the list of words that need a meaning, above the sources

#### Scenario: Meaning chosen
- **WHEN** the user opens a word from this list and chooses a meaning for its only sentence
- **THEN** the panel shows the meaning, and the word is no longer in this list and is in the list of words

#### Scenario: One sentence of two decided
- **WHEN** a word has one sentence with a chosen meaning and one without
- **THEN** it is in both lists

#### Scenario: Word the dictionary does not have
- **WHEN** a highlighted phrase or word is not in the dictionary and has no chosen meaning
- **THEN** it is in the list with its text, and its panel offers to choose a meaning

#### Scenario: Nothing to decide
- **WHEN** every highlighted sentence has a chosen meaning
- **THEN** the vault screen starts with the sources

### Requirement: Decided words are listed after the sources
While a vault is open, the vault screen SHALL list the words with a chosen meaning after the sources, in alphabetical order, with their number. These SHALL be the same words that have cards. When there are none, the list SHALL say so.

#### Scenario: Decided word
- **WHEN** a word has a chosen meaning, whether or not it is still highlighted
- **THEN** it is in the list of words

#### Scenario: No decided words
- **WHEN** no word has a chosen meaning
- **THEN** the list says there are no words with a meaning yet

### Requirement: Open a word from a list
Each word in the lists SHALL show its dictionary form and its part of speech when known. Tapping it SHALL open the word's panel, and closing the panel SHALL return to the lists.

#### Scenario: Open and close
- **WHEN** the user taps a word in either list and then closes its panel
- **THEN** the word's panel opens, and then the vault screen returns

#### Scenario: Same spelling, different part of speech
- **WHEN** a verb and a noun with the same dictionary form are listed
- **THEN** the part of speech tells them apart

### Requirement: The lists say when words are not known yet
The lists SHALL NOT say that there are no words while the words are still being looked up. Until every word file has been read, the vault screen SHALL say why the words that need a meaning cannot be listed, and SHALL NOT list any word as needing one.

#### Scenario: Looking up
- **WHEN** the vault screen is opened before the words have been looked up
- **THEN** it shows that it is working

#### Scenario: Word file downloading
- **WHEN** a word file is still downloading from iCloud
- **THEN** the vault screen says so, and lists the decided words it has read
