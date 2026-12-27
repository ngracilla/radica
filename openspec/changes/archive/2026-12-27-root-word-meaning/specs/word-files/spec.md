## ADDED Requirements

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

## MODIFIED Requirements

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
