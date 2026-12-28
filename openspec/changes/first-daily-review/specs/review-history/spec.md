## Purpose

Keeps every review answer in one plain text file in the vault, from which the whole schedule can be calculated again, so that the user's learning history outlives the app and the device.

## ADDED Requirements

### Requirement: One history file
Radica SHALL keep the review history in `reviews.jsonl` at the top of the vault, one JSON object on each line. It SHALL only add lines, and SHALL NOT change or remove a line. Every line SHALL have `schema`, `type`, `id`, `at` with the time zone offset, and `device`.

#### Scenario: Answer recorded
- **WHEN** the user answers a review
- **THEN** one line of type `review` is added with the meaning's id, the grade, the exercise and the time

#### Scenario: Meaning recorded
- **WHEN** Radica makes an id for a meaning, or first uses an id the user made
- **THEN** a line of type `sense` with the id, the word's id and the definition is added to the history; for an id Radica makes, before it is written to the word file

#### Scenario: Scheduling settings recorded
- **WHEN** the history has no line of type `scheduler`, or the last one differs from the settings the app uses
- **THEN** a line with the FSRS version and settings is added before the next answer

### Requirement: Lines the app cannot use
When reading, the app SHALL skip a line that is damaged, or whose schema or type it does not know, and SHALL leave it in the file. A line whose id was already read SHALL count once.

#### Scenario: Unknown or damaged line
- **WHEN** the history holds a line the app cannot read
- **THEN** the other lines are used, and the line stays in the file

#### Scenario: Last line without an ending
- **WHEN** the file does not end with a line break
- **THEN** the next answer still starts on a line of its own

#### Scenario: Repeated line
- **WHEN** the same line is in the file twice
- **THEN** the answer counts once

### Requirement: The history is not replaced by an empty one
When the history is in iCloud but not on the device, the app SHALL request it and SHALL NOT start a review until it has been read. When word files have ids that Radica made but there is no history file, the app SHALL say that the history is missing and SHALL create a new one only when the user asks for it.

#### Scenario: Still downloading
- **WHEN** the history is not on the device yet
- **THEN** the app says it is downloading, and nothing is written

#### Scenario: Missing history
- **WHEN** word files have ids that Radica made and `reviews.jsonl` does not exist
- **THEN** the app says the history is missing and offers to start a new one

#### Scenario: First use
- **WHEN** no word file has an id that Radica made and there is no history file
- **THEN** the file is created without asking

#### Scenario: Unreadable history
- **WHEN** the file exists and cannot be read
- **THEN** the app says so, and nothing is written

### Requirement: The history is the only record
The app SHALL calculate the whole schedule from the history and SHALL keep no other record of reviews. The same history, read by the same version of the app, SHALL give the same due dates.

#### Scenario: Reinstalled app
- **WHEN** the app is deleted, installed again and given the same vault
- **THEN** the same meanings are due on the same days

#### Scenario: Lines out of order
- **WHEN** the lines are not in time order
- **THEN** the answers are used in the order of their times
