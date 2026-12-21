## Why

The words Radica should teach are the ones the reader highlighted in Obsidian, in the context they were read. Notes clipped into `sources` already carry those highlights as `==word==` (see the `source-capture` spec), but Radica cannot yet see them. Finding them, with their sentences, is the first step towards word cards made from real reading. Issue: #20.

## What Changes

- Radica scans the notes in the `sources` folder and finds every `==...==` highlight, one word or an expression.
- Each highlight keeps its text, its sentence, its paragraph and the note it came from.
- A screen lists the sources with their highlight counts, shows a source's highlights with their sentences, and opens the note in Obsidian.
- Scanning only reads: it never changes a note.

Not included: block ids, `radica_id`, `radica_processed` and stable identity (#32), opening a note at an exact paragraph (#32), word data and cards (#34 and #35), capturing text inside the app (#48), and marking words inside Radica.

## Capabilities

### New Capabilities
- `highlight-extraction`: finding highlights in the sources and showing them with their context.

### Modified Capabilities

None.

## Impact

- `Radica/Radica/`: a highlight parser, a scan of the `sources` folder, and screens for sources and highlights are added; the vault sheet gains an entry to them.
- `Radica/RadicaTests/`: tests for the parser and the scan.
- No new dependencies and no project file changes.
