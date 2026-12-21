# vault-access Specification

## Purpose
Lets Radica open the user's Obsidian vault as a plain folder and read, create and save notes in it, so that notes stay the source of truth and no text is lost between the app and Obsidian.

## Requirements

### Requirement: Vault selection persists
The app SHALL let the user choose a vault folder and SHALL keep access to it across relaunches and phone restarts without asking again, until the user forgets it.

#### Scenario: Relaunch
- **WHEN** the user has chosen a vault and relaunches the app
- **THEN** the vault is open and its notes are listed without a prompt

#### Scenario: Restart
- **WHEN** the user has chosen a vault and restarts the phone, then opens the app
- **THEN** the vault is open and its notes are listed without a prompt

#### Scenario: Forget the vault
- **WHEN** the user forgets the vault
- **THEN** the app shows that no vault is open and asks for a folder the next time one is needed

#### Scenario: Access no longer works
- **WHEN** the saved vault can no longer be opened, for example because the folder was deleted
- **THEN** the app says so and offers to choose the vault again

### Requirement: Notes are listed and read
The app SHALL list the Markdown notes in the vault, including those in subfolders, and SHALL show the text of a note as it is on disk.

#### Scenario: List notes
- **WHEN** the vault is open
- **THEN** every `.md` file in it appears in the list, and hidden files and folders do not

#### Scenario: Read a note
- **WHEN** the user opens a note
- **THEN** its full text, including any frontmatter, is shown unchanged

### Requirement: Obsidian's edits appear
The app SHALL show changes made to the vault outside the app when the app returns to the foreground.

#### Scenario: Edit in Obsidian, no unsaved text
- **WHEN** a note is open with no unsaved changes, it is edited in Obsidian, and the user returns to the app
- **THEN** the note shows Obsidian's version

#### Scenario: New note from elsewhere
- **WHEN** a note is created in the vault on another device and the user returns to the app
- **THEN** the note appears in the list

### Requirement: Notes are created and saved
The app SHALL create new notes and save edits to existing notes, and Obsidian SHALL show them without corruption.

#### Scenario: Create a note
- **WHEN** the app creates a note
- **THEN** Obsidian shows it, and an existing note with the same name is never replaced

#### Scenario: Save an edit
- **WHEN** the user changes a note in the app and saves
- **THEN** Obsidian shows the changed note and the rest of the vault is untouched

#### Scenario: Frontmatter property
- **WHEN** the app sets a frontmatter property on a note
- **THEN** the property is added or updated, the other frontmatter and the body are unchanged, and a note without frontmatter gains a frontmatter block

### Requirement: Saving never overwrites newer text
The app SHALL NOT overwrite a note that, at the moment of saving, has changed since the app loaded it. It SHALL keep both versions: the note as it is on disk stays in place, and the app's text is saved as a new note beside it, and the user is told which. A write that another app makes after the save is outside what the app can detect.

#### Scenario: Saving after an edit elsewhere
- **WHEN** a note is open with unsaved changes, it is edited in Obsidian, and the user saves in the app
- **THEN** the note keeps Obsidian's text and a new note beside it holds the app's text

#### Scenario: Unsaved text is not replaced
- **WHEN** a note with unsaved changes is changed outside the app and the user returns to the app
- **THEN** the unsaved text stays on screen and the user is told the note changed

#### Scenario: Version set aside by iCloud
- **WHEN** iCloud has set aside a conflicting version of a note
- **THEN** that version is kept as a new note beside the original, and the user is told

### Requirement: Notes not on the device
The app SHALL handle a note that is in iCloud but not yet on the device without freezing or failing silently.

#### Scenario: Open a note that is not downloaded
- **WHEN** the user opens a note that is not on the device
- **THEN** the app requests the download, says that it is downloading, and shows the text once it arrives

### Requirement: Nothing private leaves the device
The app SHALL read and write only inside the chosen vault folder and SHALL NOT send note contents anywhere.

#### Scenario: Vault contents
- **WHEN** the app lists, reads or saves notes
- **THEN** the only files touched are inside the chosen vault folder
