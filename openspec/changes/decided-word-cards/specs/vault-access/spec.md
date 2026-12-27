## MODIFIED Requirements

### Requirement: Vault selection persists
The app SHALL let the user choose a vault folder and SHALL keep access to it across relaunches and phone restarts without asking again, until the user forgets it.

#### Scenario: Relaunch
- **WHEN** the user has chosen a vault and relaunches the app
- **THEN** the vault is open and its words and sources are shown without a prompt

#### Scenario: Restart
- **WHEN** the user has chosen a vault and restarts the phone, then opens the app
- **THEN** the vault is open and its words and sources are shown without a prompt

#### Scenario: Forget the vault
- **WHEN** the user forgets the vault
- **THEN** the app shows that no vault is open and asks for a folder the next time one is needed

#### Scenario: Access no longer works
- **WHEN** the saved vault can no longer be opened, for example because the folder was deleted
- **THEN** the app says so and offers to choose the vault again

### Requirement: Obsidian's edits appear
The app SHALL show changes made to sources and word files outside the app when the app returns to the foreground.

#### Scenario: Edit in Obsidian, no unsaved text
- **WHEN** a source or a word file is edited in Obsidian and the user returns to the app
- **THEN** the app shows what the file now holds

#### Scenario: New note from elsewhere
- **WHEN** a source or a word file is added on another device, has reached this one, and the user returns to the app
- **THEN** its highlights or its word appear

### Requirement: Notes not on the device
The app SHALL handle a source or word file that is in iCloud but not yet on the device without freezing or failing silently.

#### Scenario: Open a note that is not downloaded
- **WHEN** a source or a word file is not on the device
- **THEN** the app requests the download, says that it is downloading, and shows what it holds once it arrives

## ADDED Requirements

### Requirement: Radica's own writing keeps notes intact
The app SHALL write to the vault only to save chosen meanings in `words` and to process sources, and Obsidian SHALL show the notes without corruption. The app SHALL NOT offer to create or edit a note by hand.

#### Scenario: Create a note
- **WHEN** the app creates a word file
- **THEN** Obsidian shows it, and an existing note with the same name is never replaced

#### Scenario: Change a note
- **WHEN** the app changes a source or a word file
- **THEN** the rest of the vault is untouched

#### Scenario: Frontmatter property
- **WHEN** the app sets a frontmatter property on a note
- **THEN** the property is added or updated, the other frontmatter and the body are unchanged, and a note without frontmatter gains a frontmatter block

### Requirement: Newer text is never overwritten
The app SHALL NOT overwrite a note that, at the moment of saving, has changed since the app read it. The note SHALL stay as it is on disk until the app has read it again. A write that another app makes after the save is outside what the app can detect.

#### Scenario: Source changed before it is saved
- **WHEN** a source changes between being read and being processed
- **THEN** the source keeps the newer text, and is processed on a later scan

## REMOVED Requirements

### Requirement: Notes are listed and read
**Reason**: The vault screen lists words and sources instead of every note, and the user reads notes in Obsidian.
**Migration**: Open the note in Obsidian. A source's screen has "Open in Obsidian".

### Requirement: Notes are created and saved
**Reason**: Notes are not created or edited by hand in the app. What still applies is in "Radica's own writing keeps notes intact".
**Migration**: Create and edit notes in Obsidian.

### Requirement: Saving never overwrites newer text
**Reason**: Keeping both versions was for text typed in the app's note editor, which is removed. What still applies is in "Newer text is never overwritten".
**Migration**: None needed. Copies that Radica made earlier stay in the vault.
