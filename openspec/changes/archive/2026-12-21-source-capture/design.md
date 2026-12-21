## Context

The Web Clipper's default template writes this frontmatter: `title`, `source`, `author`, `published`, `created`, `description` and a `clippings` tag. It has no stable id. The user's clipper already turns page highlights into `==text==`, which is the marker chosen in #13. Vault access (archived) lets Radica list and read the vault; it does not yet know any folder by name. This change is a convention and its documentation, and has no app code.

## Goals / Non-Goals

**Goals:**
- A convention small enough that extraction (#20) can rely on it without special cases.
- Setup that is one setting in the clipper and a short README section.

**Non-Goals:**
- Handling notes that are not clipped: Radica looks only in `sources`.
- Anything Radica writes to a note: that belongs to #20 and #32.

## Decisions

- **One folder, `sources`, at the top of the vault, and notes stay.** Nothing moves, so there is no inbox to maintain and no extra sync events. Alternative: an inbox plus an archive folder, rejected because processed state fits in frontmatter. Subfolders of `sources` are allowed and still count.
- **Keep the clipper's own properties** (`title`, `source`, `created`, `author`, `published`, `description`, tags). They cost nothing, and `source` and `created` already answer "where from and when".
- **No language property.** Radica reads Italian only, so a fixed value would carry no information. A language property comes back with a second language, as a small change then.
- **Reserve `radica_processed` and `radica_id`.** Radica adds the first (with the date) when it has processed a note, and the second as a stable id for the note. A note without `radica_processed` is not processed. They are reserved here so the template never collides with them. Their behavior is decided in #20 and #32.
- **The clipper's `clippings` tag is kept** and is not used by Radica. The folder, not a tag, defines a source.
- **The default template, not a custom one.** It already writes the properties and the highlights Radica needs, so a custom template would only add something to maintain and keep in the repository. The only setting is its note location, `sources`. Alternative: a custom template exported into the repository, rejected as unnecessary.

## Risks / Trade-offs

- [A note is clipped to the wrong folder because the note location is not set] → Radica only reads `sources`; the setup is in the README.
- [A page's highlights are not saved as `==text==` on some pages or in some browsers] → The scenario is checked on a real page in Safari and in another browser if the user uses one.
- [The default template changes in a future clipper version] → The spec states what a clipped note must contain, so a change shows up in the check on a real page.
- [A highlight crosses formatting, such as bold or a link] → Out of scope here; extraction (#20) handles it.
