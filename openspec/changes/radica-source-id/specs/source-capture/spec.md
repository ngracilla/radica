## MODIFIED Requirements

### Requirement: Radica's property names are left to Radica
The clipper SHALL NOT write the properties that Radica adds to a note itself: `radica_processed` and `radica_source_id`.

#### Scenario: Fresh clip
- **WHEN** a page is clipped
- **THEN** the note has neither `radica_processed` nor `radica_source_id`
