## MODIFIED Requirements

### Requirement: Scanning never changes a note
Finding and listing highlights SHALL NOT create, edit, rename or move any file. The only writing to a note in `sources` SHALL be the processing described in the `source-processing` capability.

#### Scenario: Notes after a scan
- **WHEN** the sources have been scanned and no note needed processing
- **THEN** every file in the vault is byte for byte unchanged

#### Scenario: Finding highlights alone
- **WHEN** highlights are found in a note that is not processed because it changed a moment ago
- **THEN** the note is byte for byte unchanged
