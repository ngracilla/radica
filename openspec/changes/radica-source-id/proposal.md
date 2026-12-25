## Why

Radica writes `radica_id` into each source note it processes. Word cards (#35) will have their own id, `radica_word_id`, and will point back at sources, so the source property has to say what it identifies. Doing this now means no card ever refers to the old name. Issue: #78.

## What Changes

- Processing writes `radica_source_id` instead of `radica_id`.
- A source that already has `radica_id` gets the property renamed, keeping its value, so highlight identities do not change. It happens on a scan, with the same care as other processing: only after the quiet period, never over newer text.
- Until a note is renamed, its `radica_id` is still read, so nothing loses its identity in between.
- The README and the clipper's reserved names use the new name.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `source-processing`: the property is `radica_source_id`, and existing `radica_id` properties are renamed.
- `source-capture`: the property names reserved for Radica.

## Impact

- `Radica/Radica/Highlights/`: processing and scanning read and write the new name.
- `Radica/RadicaTests/`: processing tests.
- `README.md`: the reserved property names.
- The user's vault: each processed source is edited once, one frontmatter line.
