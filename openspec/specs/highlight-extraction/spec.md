# highlight-extraction Specification

## Purpose
Finds the words and expressions highlighted in the notes of the `sources` folder and shows each with its sentence and paragraph, so that word cards can be made from real reading. It only reads; it never changes a note.

## Requirements

### Requirement: Sources are scanned
The app SHALL scan the notes in the vault's `sources` folder, including its subfolders, for highlights, and SHALL ignore notes elsewhere in the vault.

#### Scenario: Note in sources
- **WHEN** a note in `sources` has highlights
- **THEN** its highlights are found

#### Scenario: Note outside sources
- **WHEN** a note outside `sources` has highlights
- **THEN** its highlights are not found

#### Scenario: No sources folder
- **WHEN** the vault has no `sources` folder
- **THEN** the app says there are no sources yet and how to create them

### Requirement: Highlights are found
The app SHALL find every `==text==` in a note's body, whether it holds one word or an expression, including several in one paragraph.

#### Scenario: One word
- **WHEN** a paragraph contains `particolari ==accortezze== ed il successo`
- **THEN** the highlight `accortezze` is found

#### Scenario: Expression
- **WHEN** a paragraph contains `==a scatola chiusa==`
- **THEN** the highlight `a scatola chiusa` is found as one highlight

#### Scenario: Several in a paragraph
- **WHEN** a paragraph contains two highlights
- **THEN** both are found, each with the same paragraph

#### Scenario: Empty or unmatched marker
- **WHEN** a note contains `====` or a single `==` with no closing `==`
- **THEN** no highlight is found for it

### Requirement: Code, math and frontmatter are ignored
The app SHALL NOT treat `==` as a highlight inside frontmatter, fenced code blocks, inline code or math.

#### Scenario: Frontmatter
- **WHEN** a note's frontmatter contains `==`
- **THEN** no highlight is found there

#### Scenario: Code
- **WHEN** a fenced code block or an inline code span contains `a == b`
- **THEN** no highlight is found there

### Requirement: Highlights keep their context
Each highlight SHALL keep its text, its sentence, its paragraph and the note it came from. The sentence and the paragraph SHALL be readable text, without link addresses or emphasis marks; highlights in the sentence SHALL stay marked as `==text==`.

#### Scenario: Sentence
- **WHEN** a paragraph has several sentences and one holds a highlight
- **THEN** the highlight's sentence is that one sentence, with the highlight text in it

#### Scenario: Readable context
- **WHEN** the sentence contains a link, bold text or an image
- **THEN** the sentence shows the link's text, the bold text without its marks, and no image

#### Scenario: Highlight inside a link or bold text
- **WHEN** a highlight is inside a link or bold text
- **THEN** the highlight's text is the words, without the link address or marks

### Requirement: Sources and highlights are listed
The app SHALL list the sources with the number of highlights in each, and SHALL show a source's highlights with their sentences.

#### Scenario: List of sources
- **WHEN** the user opens the sources
- **THEN** each note in `sources` is listed with its number of highlights

#### Scenario: Highlights of a source
- **WHEN** the user opens a source
- **THEN** each of its highlights is listed with its sentence

#### Scenario: Source without highlights
- **WHEN** a note in `sources` has no highlights
- **THEN** it is listed with zero highlights

### Requirement: Changes in the sources appear
The app SHALL pick up highlights added, changed or removed outside the app when the app returns to the foreground.

#### Scenario: New highlight in Obsidian
- **WHEN** a word is highlighted in a source in Obsidian and the user returns to the app
- **THEN** the word appears among the source's highlights

### Requirement: Notes not on the device
The app SHALL NOT wait on a source that is in iCloud but not yet on the device; it SHALL request the download and say so.

#### Scenario: Source not downloaded
- **WHEN** a note in `sources` is not on the device
- **THEN** the download is requested, the source is marked as downloading, and its highlights appear once it arrives

### Requirement: Open the source in Obsidian
The app SHALL open a source note in Obsidian from the source and from its highlights.

#### Scenario: Open
- **WHEN** the user chooses to open a source and Obsidian is installed
- **THEN** Obsidian opens that note

#### Scenario: Obsidian cannot be opened
- **WHEN** Obsidian cannot be opened
- **THEN** the app says so and stays where it is

### Requirement: Scanning never changes a note
Finding and listing highlights SHALL NOT create, edit, rename or move any file. The only writing to a note in `sources` SHALL be the processing described in the `source-processing` capability.

#### Scenario: Notes after a scan
- **WHEN** the sources have been scanned and no note needed processing
- **THEN** every file in the vault is byte for byte unchanged

#### Scenario: Finding highlights alone
- **WHEN** highlights are found in a note that is not processed because it changed a moment ago
- **THEN** the note is byte for byte unchanged
