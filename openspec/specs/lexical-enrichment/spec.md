# lexical-enrichment Specification

## Purpose
Turns a highlighted word or phrase and its sentence into word data for a card, using a dictionary bundled in the app, and says where each piece of data came from.

## Requirements

### Requirement: Word data from a highlight
The app SHALL produce word data for each highlight: its dictionary form (lemma), part of speech, gender for a noun, the auxiliary for a verb, a definition, forms, and origin. When the lemma has several senses it SHALL use the first as the definition and keep the others available.

#### Scenario: Noun
- **WHEN** the highlight is a noun in the plural, such as *gatti*
- **THEN** the lemma is *gatto*, with its part of speech, gender, first definition, forms and origin

#### Scenario: Several senses
- **WHEN** the lemma has several senses
- **THEN** the first is the definition and the others are available

### Requirement: Dictionary form of a single word
The app SHALL propose the lemma with Apple's language tools and confirm it against the dictionary. When the proposal is not a lemma the dictionary lists for that form and the dictionary has one candidate, the app SHALL use the candidate. When several candidates exist, the app SHALL prefer the one whose part of speech matches how the language tools read the word in its sentence, then the proposal, and otherwise the first candidate, keeping the others available.

#### Scenario: Proposal confirmed
- **WHEN** the proposed lemma is one the dictionary lists for the form
- **THEN** that lemma is used

#### Scenario: Proposal rejected
- **WHEN** the proposed lemma is not in the dictionary and the dictionary lists exactly one lemma for the form
- **THEN** that lemma is used

#### Scenario: Several candidates
- **WHEN** the dictionary lists several lemmas for the form and the proposal is one of them
- **THEN** the proposal is used and the others are kept as candidates

#### Scenario: Noun or verb reading
- **WHEN** a form could be a noun or a verb form and the language tools read it as a noun in its sentence
- **THEN** the noun lemma is used, and the verb lemma is kept as a candidate

#### Scenario: Unknown word
- **WHEN** neither the language tools nor the dictionary know the form
- **THEN** the highlight has no word data

### Requirement: Verbs with an auxiliary or pronoun
A highlight made of a verb form with an auxiliary or pronouns SHALL be resolved to the verb. The word data SHALL record the auxiliary the verb takes, and a reflexive verb SHALL be resolved to its reflexive infinitive and take *essere*. A pronoun *mi, ti, si, ci* or *vi* SHALL NOT make a verb reflexive when the verb is known to be in another person. The highlight's own form SHALL be kept as an example.

#### Scenario: Compound tense
- **WHEN** the highlight is *ho mangiato*
- **THEN** the lemma is *mangiare*, the auxiliary is *avere*, and *ho mangiato* is kept with its sentence

#### Scenario: Verb taking essere
- **WHEN** the highlight is *sono partito*
- **THEN** the lemma is *partire* and the auxiliary is *essere*

#### Scenario: Reflexive verb
- **WHEN** the highlight is *mi lavo*
- **THEN** the lemma is *lavarsi* and the auxiliary is *essere*

#### Scenario: Pronoun that is not reflexive
- **WHEN** the highlight is *mi piace*
- **THEN** the lemma is *piacere*

### Requirement: Nouns with an article
A highlight made of a noun with an article SHALL be resolved to the noun.

#### Scenario: Article dropped
- **WHEN** the highlight is *i gatti*
- **THEN** the lemma is *gatto*

### Requirement: Phrases are one unit
A highlighted phrase SHALL stay one unit. A phrase the dictionary lists SHALL be looked up as it is. A verb-led phrase SHALL be named by its infinitive, reflexive when the phrase has a reflexive pronoun for the verb's own person, and the form met in the source SHALL be kept as an example. A phrase the dictionary does not list SHALL keep its headword, have no definition from the app, and be marked "Unconfirmed".

#### Scenario: Phrase in the dictionary
- **WHEN** the highlight is a phrase the dictionary has as an entry
- **THEN** its entry is used

#### Scenario: Inflected verb phrase
- **WHEN** the highlight is *tirando le somme*
- **THEN** the headword is *tirare le somme* and *tirando le somme* is kept as the form seen

#### Scenario: Reflexive verb phrase
- **WHEN** the highlight is *darmi da fare*
- **THEN** the headword is *darsi da fare*

#### Scenario: Phrase not in the dictionary
- **WHEN** the highlight is a phrase the dictionary does not have
- **THEN** it keeps its headword, shows no definition, and is marked "Unconfirmed"

### Requirement: Highlights that cannot be resolved are kept
A highlight for which no word data can be found SHALL keep its text, sentence and paragraph, SHALL say quietly "Couldn't find this one", and SHALL NOT be dropped.

#### Scenario: No entry
- **WHEN** no entry can be found for a highlight
- **THEN** the highlight is listed with its text and sentence and the line "Couldn't find this one"

### Requirement: The source sentence is the first example
The first example of a word SHALL be the highlight's own sentence, with the highlighted text emphasized and without the `==` marks. The app SHALL NOT add example sentences written by a language model.

#### Scenario: Example from the source
- **WHEN** word data is shown for a highlight
- **THEN** its first example is the source sentence with the highlighted text emphasized

### Requirement: Forms labelled in Italian
The app SHALL show the forms the dictionary has for the lemma, labelled in Italian. Verbs SHALL show the gerund, the present and past participles, and the present and imperfect indicative; nouns and adjectives SHALL show their number and gender forms. A form without a known label SHALL be left out, and a word with no forms SHALL show none.

#### Scenario: Noun forms
- **WHEN** the lemma is a noun with a plural
- **THEN** its singular and plural are shown with Italian labels

#### Scenario: Verb forms
- **WHEN** the lemma is a verb
- **THEN** the gerund, participles, and present and imperfect indicative are shown with Italian labels

### Requirement: Each field records its source
Each field of the word data SHALL record where it came from: Italian Wiktionary, Morph-it!, Apple's language tools, a rule of the app, or the user's own source.

#### Scenario: Sources recorded
- **WHEN** word data is produced
- **THEN** its lemma, definition, forms, origin and example each name their source

### Requirement: Works offline from a bundled dictionary
The app SHALL read word data from a dictionary file inside the app and SHALL NOT use the network to do so. When the file is missing, the app SHALL say that the dictionary is not installed, and the highlights SHALL still be listed.

#### Scenario: No network
- **WHEN** the device is offline
- **THEN** word data is produced as usual

#### Scenario: Dictionary file missing
- **WHEN** the app is built without the dictionary file
- **THEN** the highlights are listed and the app says the dictionary is not installed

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
