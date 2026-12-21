## Why

Radica extracts the words a reader highlights in Obsidian (#20). For that it has to know where clipped notes live and what they look like. Today the Web Clipper saves pages wherever it is pointed, with no fixed folder, so there is nothing for Radica to rely on. Issue: #30.

## What Changes

- Clipped pages go to one folder in the vault, `sources`, and stay there. Nothing is moved when Radica has processed a note.
- The Web Clipper's default template, with its note location set to `sources`, already saves each page with the properties Radica needs and keeps the page's highlights in the note as `==word==`. No custom template is needed.
- The names Radica will use for its own frontmatter properties are reserved, so nothing in the clipper ever writes them.
- The README says how to set the clipper up.

Not included: any app code, reading or extracting highlights (#20), listing sources (#31), marking a note as processed (#32), and capturing text inside the app (#48).

## Capabilities

### New Capabilities
- `source-capture`: the `sources` folder and the shape of a clipped note.

### Modified Capabilities

None.

## Impact

- `README.md`: a short section on setting up the clipper.
- No app code, no tests, no project file changes.
- Setup on each device that clips: the clipper's default template with its note location set to `sources`.
