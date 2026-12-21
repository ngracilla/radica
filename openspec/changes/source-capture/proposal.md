## Why

Radica extracts the words a reader highlights in Obsidian (#20). For that it has to know where clipped notes live and what they look like. Today the Web Clipper saves pages wherever it is pointed, with no fixed folder, so there is nothing for Radica to rely on. Issue: #30.

## What Changes

- Clipped pages go to one folder in the vault, `sources`, and stay there. Nothing is moved when Radica has processed a note.
- A Web Clipper template saves each page with the properties Radica needs and keeps the page's highlights in the note as `==word==`.
- The template is kept in the repository, so it can be imported again.
- The names Radica will use for its own frontmatter properties are reserved, so the template never writes them.

Not included: any app code, reading or extracting highlights (#20), listing sources (#31), marking a note as processed (#32), and capturing text inside the app (#48).

## Capabilities

### New Capabilities
- `source-capture`: the `sources` folder, the shape of a clipped note, and the template that produces it.

### Modified Capabilities

None.

## Impact

- `docs/clipper/`: the exported Web Clipper template.
- `README.md`: a short section on setting up the clipper.
- No app code, no tests, no project file changes.
- Setup on each device that clips: the template imported in the Web Clipper.
