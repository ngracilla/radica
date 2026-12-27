## ADDED Requirements

### Requirement: A written form leads to its own part of speech
In the bundled dictionary, a written form that a source gives for a verb, noun, adjective or adverb SHALL lead only to entries of that part of speech, even when entries of another part of speech are spelled the same.

#### Scenario: Verb form shared spelling
- **WHEN** the highlight is *diede*, and *dare* is both a verb and a noun
- **THEN** only the verb is found, with or without a reading from the language tools

#### Scenario: Noun form
- **WHEN** a source gives a form as the plural of a noun, and a verb is spelled like that noun
- **THEN** the form does not lead to the verb through that source

### Requirement: Words without a definition are found
The dictionary SHALL include verbs, nouns, adjectives and adverbs that its source lists without a definition. When a form could lead to entries of the same part of speech with and without a definition, and the language tools propose neither, the app SHALL prefer one with a definition. A reflexive verb whose own entry has no definition SHALL show the plain verb's definition when it has one.

#### Scenario: Verb without a definition
- **WHEN** the highlight is a form of a verb that has no definition, such as *stampare*
- **THEN** the lemma is that verb, with its part of speech and the forms the dictionary has

#### Scenario: Reflexive verb without its own definition
- **WHEN** the highlight is a reflexive verb whose own entry has no definition and the plain verb has one
- **THEN** the headword is the reflexive infinitive, with the plain verb's definition

#### Scenario: Defined entry preferred
- **WHEN** two entries of the same part of speech match and only one has a definition
- **THEN** the one with a definition is used

### Requirement: Dictionary quality is checked
The project SHALL check a built dictionary for named words that must be found, and SHALL measure, against annotated Italian text, how often the right entry is listed and how often it is chosen first without a sentence. The check SHALL fail when a figure is below its lowest accepted value.

#### Scenario: Coverage falls
- **WHEN** a rebuilt dictionary has a figure below its lowest accepted value
- **THEN** the check fails and names the figure

#### Scenario: Named word wrong
- **WHEN** *diede* leads to an entry that is not a verb
- **THEN** the check fails and names the word

## MODIFIED Requirements

### Requirement: Highlights show their word data
A source's screen SHALL show, under each highlight, its dictionary form and first definition, with the mark "Unconfirmed" when that applies, and SHALL open the word's panel when the user chooses them. For a word the dictionary has without a definition, it SHALL show the dictionary form and say there is no definition.

#### Scenario: Highlight with data
- **WHEN** a source's highlights are shown and one resolves to an entry
- **THEN** its dictionary form and first definition are shown, and choosing them opens the word's panel

#### Scenario: Entry without a definition
- **WHEN** a highlight resolves to an entry that has no definition
- **THEN** its dictionary form is shown with a line saying there is no definition, and choosing it opens the word's panel

#### Scenario: Unconfirmed phrase
- **WHEN** a highlight is a phrase the dictionary does not have
- **THEN** its headword is shown with the mark "Unconfirmed" and no definition
