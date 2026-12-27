# word-files Specification

## Purpose
Lets the user decide which meaning a highlighted word has in its sentence, and keeps that decision in one plain Markdown file for each word in the vault, which the user can also read and edit in Obsidian.

## Requirements

### Requirement: Choose a meaning for a sentence
The user SHALL be able to choose the meaning of a highlighted word in one of their sentences, from the meanings already chosen for that word and all the definitions the dictionary has for it, or by writing their own. The sentence SHALL be visible while choosing. Radica SHALL NOT choose a meaning by itself.

#### Scenario: Dictionary definition
- **WHEN** the user taps a definition for a sentence
- **THEN** it is saved as that sentence's meaning, and the panel shows the sentence under it

#### Scenario: Own definition
- **WHEN** the user writes a definition and saves it
- **THEN** it is saved as that sentence's meaning

#### Scenario: Empty definition
- **WHEN** the text the user wrote is empty or only spaces
- **THEN** it cannot be saved

#### Scenario: Word the dictionary does not have
- **WHEN** a highlight is a phrase or word the dictionary does not have
- **THEN** the user can write a definition for it, and it is saved in the same way

### Requirement: Correct the word
While choosing, the user SHALL be able to choose a definition from another dictionary entry that the written form could lead to, or type a dictionary form. For a typed form, the app SHALL offer the definitions of the entries it finds, and SHALL let the user write a definition whether or not it finds any. For a word the dictionary has, the meaning SHALL be saved under the word chosen. For a word the dictionary does not have, a typed form SHALL be used as the root word unless the user chooses to move the sentence to it; the app SHALL show which of the two will happen before a definition is chosen.

#### Scenario: Another entry
- **WHEN** a highlight was looked up as a noun and the user chooses a definition of the verb with the same spelling
- **THEN** the meaning is saved in the verb's file and the sentence is on the verb's card

#### Scenario: Typed dictionary form
- **WHEN** *mi pento* was not found, the user types *pentirsi* and chooses to move the sentence to it
- **THEN** the definitions of *pentirsi* are offered, and choosing one puts the sentence on the card for *pentirsi*

#### Scenario: Typed form for a word the dictionary has
- **WHEN** a word was looked up as the wrong dictionary word and the user types the right one
- **THEN** choosing a definition puts the sentence on the card for the typed word

#### Scenario: Typed form the dictionary does not have
- **WHEN** the user moves the sentence to a typed form that is not in the dictionary and writes a definition
- **THEN** the meaning is saved in a file for the typed form

### Requirement: One file for each word
Saving a meaning SHALL create or update one Markdown file for the word in the vault's `words` folder, creating the folder when needed. A word is a dictionary form with its part of speech. The file SHALL hold `radica_word_id`, the dictionary form, the part of speech when known, the gender of a noun and the auxiliary of a verb when known, and each chosen meaning with its sentences. Each sentence SHALL have the highlighted text in bold and a labelled link to its source, at its paragraph when the paragraph has a block id. No file SHALL be created for a word without a chosen meaning.

#### Scenario: First meaning
- **WHEN** the user chooses the first meaning for a word
- **THEN** a file named after the dictionary form is created in `words`, and Obsidian shows it with a working link to the source

#### Scenario: Second sentence, same meaning
- **WHEN** the user chooses a meaning the file already holds for another sentence
- **THEN** the sentence is added under that meaning and the meaning is not repeated

#### Scenario: Second meaning
- **WHEN** the user chooses a different meaning for another sentence
- **THEN** the same file holds both meanings, each with its own sentence

#### Scenario: Same spelling, different part of speech
- **WHEN** a file for the verb *potere* exists and the user chooses a meaning of the noun *potere*
- **THEN** the noun gets its own file with a different name, and the verb's file is not changed

#### Scenario: File of the user's own
- **WHEN** `words` already has a file with the word's name that Radica did not write
- **THEN** that file is not changed and Radica uses a different name

### Requirement: The word file is the source of the choice
The app SHALL read chosen meanings from the word files when it scans the vault, and SHALL keep no other copy of them. A change the user makes to a word file in Obsidian SHALL be shown when the app returns to the foreground.

#### Scenario: Relaunch
- **WHEN** the user has chosen a meaning and relaunches the app
- **THEN** the sentence is still shown under that meaning

#### Scenario: Definition edited in Obsidian
- **WHEN** the user rewrites a definition in the word file and returns to the app
- **THEN** the panel shows the user's text

#### Scenario: Sentence removed in Obsidian
- **WHEN** the user deletes a sentence's line from the word file and returns to the app
- **THEN** the sentence has no meaning again

#### Scenario: Choice made before the source was processed
- **WHEN** a meaning was chosen for a sentence whose paragraph had no block id, and the paragraph gains one later
- **THEN** the sentence keeps its meaning

#### Scenario: Highlight in a list
- **WHEN** a meaning is chosen for a highlight in a list item
- **THEN** the choice is kept, and the link opens the source

### Requirement: Change a choice
The user SHALL be able to choose a different meaning, or a different word, for a sentence that has one. The sentence SHALL move to the new meaning. A meaning left without sentences SHALL be removed only when its text is exactly one of the dictionary's definitions of the word and nothing else is written under it. Radica SHALL NOT delete a word file.

#### Scenario: Different meaning
- **WHEN** the user changes a sentence from one definition to another
- **THEN** the file holds the sentence only under the new one

#### Scenario: Own definition left empty
- **WHEN** the last sentence is moved away from a definition the user wrote, or a dictionary definition the user rewrote in Obsidian
- **THEN** that definition stays in the file

#### Scenario: Different word
- **WHEN** the user moves a sentence to another word
- **THEN** the sentence is saved in the other word's file before it is removed from the first one

### Requirement: The user's edits are kept
When Radica updates a word file, it SHALL change only the lines the choice affects. It SHALL NOT overwrite a file that changed after it was read: it SHALL read the file again and apply the choice to the new text. When a choice cannot be saved, the app SHALL say so and SHALL show what the word files hold.

#### Scenario: Notes in the file
- **WHEN** the user has added notes, properties or tags to a word file and then chooses another meaning in the app
- **THEN** everything the user added is unchanged

#### Scenario: File changed while saving
- **WHEN** a word file changes between being read and being saved
- **THEN** the file holds both the other change and the choice

#### Scenario: Saving a first choice fails
- **WHEN** a sentence has no meaning and the file cannot be written
- **THEN** the app says the choice was not saved, and the sentence still has no meaning

#### Scenario: Changing a choice fails
- **WHEN** a sentence has a meaning and the file cannot be written for a new one
- **THEN** the app says the change was not saved, and the sentence is still shown under its earlier meaning

#### Scenario: Move to another word half done
- **WHEN** the sentence was saved in the other word's file but could not be removed from the first one
- **THEN** the app says so, and the sentence is shown on both words' cards

### Requirement: Word files not on the device
When a file in `words` is in iCloud but not on the device, the app SHALL request it. Until every word file has been read, the app SHALL NOT mark cards as undecided and SHALL NOT save a choice, and SHALL say why when the user tries to choose.

#### Scenario: Files still downloading
- **WHEN** the user tries to choose a meaning while a word file is downloading
- **THEN** the app says the word files are still downloading, and no second file is made for the word

### Requirement: The source screen shows the choice
A source's screen SHALL show, under a highlight with a chosen meaning, the word and the meaning chosen in place of the ones looked up, and choosing them SHALL open the same panel as the word's card.

#### Scenario: Chosen meaning
- **WHEN** a highlight has a chosen meaning
- **THEN** the source's screen shows that word and meaning under it

### Requirement: Use a root word's meaning
For a word the dictionary does not have, the user SHALL be able to enter the word it comes from and choose one of that root word's definitions. The meaning SHALL be saved for the word that was read, and its file SHALL record the root word. For every sentence of a word with a recorded root, the app SHALL offer the root's definitions without the user entering it again. The app SHALL NOT choose a meaning for those sentences. The user MAY correct the root word in the file.

#### Scenario: Root word entered
- **WHEN** *corpicino* is not in the dictionary, and the user enters *corpo* and chooses one of its definitions
- **THEN** the definition is saved in the file for *corpicino*, which records *corpo* as its root, and no file is made for *corpo*

#### Scenario: Another sentence with the same word
- **WHEN** *corpicino* is highlighted in a second sentence
- **THEN** that sentence is on the same card and needs a meaning, and the definitions of *corpo* are offered for it

#### Scenario: File without a root
- **WHEN** the file for *corpicino* holds a meaning the user wrote, and the user then chooses a definition of *corpo* for another sentence
- **THEN** the root is added to the file, and everything else in it is unchanged

#### Scenario: Root corrected in Obsidian
- **WHEN** the user changes the root in the file and returns to the app
- **THEN** the definitions of the new root are offered, and the chosen meanings are unchanged

#### Scenario: Unused definition of the root
- **WHEN** the last sentence is moved away from an unedited definition of the root
- **THEN** that meaning is removed, as for a definition of the word itself

#### Scenario: Root the dictionary does not have
- **WHEN** the entered word is not in the dictionary
- **THEN** the app says so, and the user can write a meaning for the word that was read
