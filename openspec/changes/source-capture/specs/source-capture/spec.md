## Purpose

Defines where clipped web pages are saved in the vault and what a clipped note contains, so Radica can find sources and the words highlighted in them.

## ADDED Requirements

### Requirement: Clipped pages go to the sources folder
The Web Clipper template SHALL save each clipped page as a note in the `sources` folder at the top of the vault, and notes SHALL stay there.

#### Scenario: Clip a page
- **WHEN** a page is clipped with the template
- **THEN** a new note appears in the vault's `sources` folder and nowhere else

#### Scenario: Nothing is moved
- **WHEN** a clipped note has been read or marked as processed
- **THEN** it is still in the `sources` folder

### Requirement: Clipped notes have the properties Radica needs
Each clipped note SHALL have frontmatter with the page title, the source address and the date it was created.

#### Scenario: Properties of a clipped note
- **WHEN** a page is clipped with the template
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
The template SHALL NOT write the properties that Radica adds to a note itself: `radica_processed` and `radica_id`.

#### Scenario: Fresh clip
- **WHEN** a page is clipped with the template
- **THEN** the note has neither `radica_processed` nor `radica_id`

### Requirement: The template is kept in the repository
The repository SHALL contain the exported Web Clipper template, and the README SHALL say how to import it.

#### Scenario: Import the template
- **WHEN** the file in `docs/clipper/` is imported in the Web Clipper
- **THEN** the template appears with its folder, properties and highlight setting
