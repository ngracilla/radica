## ADDED Requirements

### Requirement: Root word in the panel
The panel of a word with a recorded root SHALL show the root word under the lemma. The root's definitions that have not been chosen SHALL be shown in place of the word's own dictionary definitions, with the root named above them. The front of the card SHALL NOT show the root.

#### Scenario: Word with a root
- **WHEN** the panel of *corpicino* opens and its root is *corpo*
- **THEN** the title is *corpicino*, "da corpo" is under it, the chosen meaning is shown with its sentence, and the other definitions of *corpo* are folded under "Dal dizionario: corpo"

#### Scenario: Word without a root
- **WHEN** the panel of a word without a recorded root opens
- **THEN** no root is mentioned
