## ADDED Requirements

### Requirement: Each meaning has a lasting id
Every meaning in a word file that has a definition and at least one sentence SHALL have one id, written as a block id at the end of its definition. An id that Radica makes SHALL be `s-` followed by six lowercase letters or digits, such as `^s-4kd9qx`. A block id that the user already put there SHALL be used as the meaning's id. Radica SHALL add missing ids once every word file has been read and the review history is available. An id SHALL be unique in the vault and SHALL NOT change when the definition is edited or the meaning is moved. Adding an id SHALL change only the definition's last line. The id SHALL NOT be shown in the app.

#### Scenario: Meanings saved earlier
- **WHEN** the vault holds word files without ids and the app reads them
- **THEN** each meaning with a sentence gains an id, and everything else in the files is unchanged

#### Scenario: New meaning
- **WHEN** the user chooses a new meaning for a sentence
- **THEN** that meaning has an id when the choice has been saved and the word files have been read again

#### Scenario: Definition edited in Obsidian
- **WHEN** the user rewrites a definition and leaves its id
- **THEN** the meaning keeps its id

#### Scenario: Id deleted
- **WHEN** the user deletes an id but leaves the definition as it was when the id was made
- **THEN** the same id is put back

#### Scenario: Id and definition both replaced
- **WHEN** neither the id nor the earlier definition is in the file any more
- **THEN** the meaning gets a new id and is reviewed as new

#### Scenario: Copied id
- **WHEN** two meanings have the same id
- **THEN** one keeps it, and in the other it is replaced by a new one

#### Scenario: The user's own block id
- **WHEN** a definition already ends with a block id the user made
- **THEN** it is the meaning's id, the word file is not changed, and no second id is added
