# source-processing Specification

## Purpose
Marks a source as processed by Radica and gives each of its highlights a stable identity, by lightly editing the note, so that things built from a highlight can point back at its exact paragraph.

## Requirements

### Requirement: Sources are processed automatically
The app SHALL process a note in `sources` by itself when it scans, without the user asking, when the note has highlights and no id, or has a highlight in a plain paragraph that does not end in a block id. Processing SHALL add `radica_source_id` and `radica_processed` to the frontmatter, and a block id at the end of each plain paragraph that has a highlight, and SHALL change nothing else in the note, apart from replacing an old property name. `radica_processed` SHALL hold the date and time of the processing.

#### Scenario: Newly clipped note
- **WHEN** a note in `sources` has highlights and no `radica_source_id`
- **THEN** it gains `radica_source_id`, `radica_processed` and a block id on each plain paragraph with a highlight, and its other text is unchanged

#### Scenario: Highlight added later
- **WHEN** a processed note gains a highlight in a plain paragraph without a block id
- **THEN** that paragraph gains a block id, the existing ids and `radica_source_id` are kept, and `radica_processed` holds the new time

#### Scenario: Highlight in a paragraph that already has an id
- **WHEN** a highlight is added to a paragraph that already ends in a block id
- **THEN** the note is not changed

#### Scenario: Paragraph with an id of its own
- **WHEN** a paragraph with a highlight already ends in a block id that Obsidian or the user wrote
- **THEN** that id is used and no second id is added

#### Scenario: Note without highlights
- **WHEN** a note in `sources` has no highlights and no `radica_id`
- **THEN** it is not changed

### Requirement: Only plain paragraphs get a block id
The app SHALL add block ids only to plain paragraphs. Highlights in list items, quotes, headings and table rows SHALL still be found and listed, and SHALL NOT cause any change to the note.

#### Scenario: Highlight in a list
- **WHEN** a note's only highlight is in a list item
- **THEN** the highlight is listed and the note is not changed

### Requirement: Notes are processed only when quiet
The app SHALL NOT process a note that was changed in the last few minutes. Its highlights SHALL still be listed at once, and it SHALL be processed on a later scan.

#### Scenario: Note just highlighted in Obsidian
- **WHEN** a note was changed a minute ago and the app scans
- **THEN** its highlights are listed and the note is not written

#### Scenario: Note left alone
- **WHEN** a note has not changed for the quiet period and the app scans
- **THEN** it is processed

### Requirement: Processing never overwrites newer text
The app SHALL NOT overwrite a note that has changed since it was read for processing. It SHALL leave the note as it is and try again on a later scan. It SHALL NOT process a note that is not on the device.

#### Scenario: Note changed while processing
- **WHEN** a note changes between being read and being saved by processing
- **THEN** the note keeps the other change, nothing is lost, and processing is tried again on a later scan

### Requirement: Highlights have a stable identity
Each highlight in a processed note SHALL have an identity made of its note's `radica_source_id`, its paragraph's block id, its text and which occurrence of that text it is in the paragraph. The identity SHALL stay the same when the note is edited elsewhere or renamed, as long as the paragraph keeps its block id and the highlighted text is unchanged.

#### Scenario: Two highlights in one paragraph
- **WHEN** a paragraph has two highlights
- **THEN** they share one block id and have different identities

#### Scenario: Same text twice in a paragraph
- **WHEN** a paragraph highlights the same text twice
- **THEN** they have different identities, by occurrence

#### Scenario: Note renamed
- **WHEN** a processed note is renamed in Obsidian
- **THEN** its highlights keep their identities

#### Scenario: Text added before the highlight
- **WHEN** text is added before a highlight in its paragraph
- **THEN** the highlight keeps its identity

### Requirement: Copied notes get their own id
The app SHALL give a note a new `radica_source_id` when another note in `sources` has the same one, keeping the id on the note that was processed first.

#### Scenario: Copy of a processed note
- **WHEN** a processed note is copied in Obsidian and both are in `sources`
- **THEN** one keeps its `radica_source_id` and the other receives a new one

### Requirement: Readable text without block ids
The app SHALL show a highlight's sentence and paragraph without the block id at the end of the paragraph.

#### Scenario: Sentence of a processed paragraph
- **WHEN** a processed paragraph ends in a block id
- **THEN** the sentence and paragraph of its highlights do not show it

### Requirement: Open a highlight at its paragraph
The app SHALL open a processed highlight in Obsidian at its paragraph, and SHALL open the note when Obsidian cannot open a paragraph.

#### Scenario: Open a processed highlight
- **WHEN** the user opens a highlight in a processed note and Obsidian is installed
- **THEN** Obsidian opens the note at the highlight's paragraph

#### Scenario: Highlight without a block id
- **WHEN** the user opens a highlight in a list item, which has no block id
- **THEN** Obsidian opens the note

### Requirement: Processing is visible and reversible by hand
The app SHALL show whether a source has been processed. Radica's additions SHALL be ordinary Obsidian text, so that deleting them by hand leaves a valid note, and the app SHALL process the note again afterwards.

#### Scenario: Processed state
- **WHEN** the user looks at the sources
- **THEN** each source shows whether it has been processed

#### Scenario: Properties removed by hand
- **WHEN** the user removes `radica_source_id` and the block ids from a note in Obsidian
- **THEN** the note is processed again on a later scan and its highlights are still listed

### Requirement: The old property name is replaced
The app SHALL rename `radica_id` to `radica_source_id` in a note in `sources` that has the first and not the second, keeping the value and changing nothing else for the rename. The quiet period and the protection of newer text SHALL apply. Until the note is renamed, the app SHALL use the value of `radica_id` as the note's id.

#### Scenario: Processed note with the old name
- **WHEN** a quiet note in `sources` has `radica_id` and needs no other processing
- **THEN** the property is named `radica_source_id` with the same value, and the rest of the note, including `radica_processed`, is unchanged

#### Scenario: Highlights since removed
- **WHEN** a quiet note in `sources` has `radica_id` and no highlights
- **THEN** the property is renamed

#### Scenario: Identity is kept
- **WHEN** a note is renamed from `radica_id` to `radica_source_id`
- **THEN** its highlights have the same identities before and after

#### Scenario: Not yet renamed
- **WHEN** a note with `radica_id` was changed a moment ago
- **THEN** it is not written, and it counts as processed with that id

#### Scenario: Both names present
- **WHEN** a note has both `radica_id` and `radica_source_id`
- **THEN** `radica_source_id` is the note's id and `radica_id` is left as it is
