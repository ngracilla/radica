# source-capture Specification

## Purpose
Defines where clipped web pages are saved in the vault and what a clipped note contains, so Radica can find sources and the words highlighted in them.

## Requirements

### Requirement: Clipped pages go to the sources folder
The Web Clipper, with the default template's note location set to `sources`, SHALL save each clipped page as a note in the `sources` folder at the top of the vault, and notes SHALL stay there.

#### Scenario: Clip a page
- **WHEN** a page is clipped
- **THEN** a new note appears in the vault's `sources` folder and nowhere else

#### Scenario: Nothing is moved
- **WHEN** a clipped note has been read or marked as processed
- **THEN** it is still in the `sources` folder

### Requirement: Clipped notes have the properties Radica needs
Each clipped note SHALL have frontmatter with the page title, the source address and the date it was created.

#### Scenario: Properties of a clipped note
- **WHEN** a page is clipped
- **THEN** the note's frontmatter has `title`, `source` and `created`

### Requirement: Highlights stay in the note
Highlights made on the page before clipping SHALL appear in the note's text as `==highlighted text==`.

#### Scenario: Page with highlights
- **WHEN** a page with highlighted words is clipped
- **THEN** each highlight appears in the note body in the form `==text==`, in its place in the sentence

#### Scenario: Page without highlights
- **WHEN** a page with no highlights is clipped
- **THEN** the note body has no `==` markers

### Requirement: Radica's property names are left to Radica
The clipper SHALL NOT write the properties that Radica adds to a note itself: `radica_processed` and `radica_source_id`.

#### Scenario: Fresh clip
- **WHEN** a page is clipped
- **THEN** the note has neither `radica_processed` nor `radica_source_id`

### Requirement: The clipper setup is documented
The README SHALL say to use the Web Clipper's default template with its note location set to `sources`, and SHALL name the properties reserved for Radica.

#### Scenario: Set up the clipper
- **WHEN** a reader follows the README's clipper section
- **THEN** clipped pages land in `sources` and no setting other than the note location is needed
