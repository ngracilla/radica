Each task says who does it: (you) in Obsidian or the browser, (agent) the coding agent from the command line.

## 1. Build the template

- [ ] 1.1 (you) In the Web Clipper, create a template that saves to the `sources` folder of the Radica vault, keeps the default properties (`title`, `source`, `author`, `published`, `created`, `description`, tags) with the page's highlights kept in the note; check the result in step 1.2
- [ ] 1.2 (you) Clip a page that has highlighted words, and check that the note is in `sources`, has `title`, `source` and `created`, shows each highlight as `==text==` in its sentence, and has no `radica_processed` or `radica_id`
- [ ] 1.3 (you) Clip a page without highlights and check that the body has no `==`, and clip the same kind of page on the iPhone if the clipper is used there
- [ ] 1.4 (you) Export the template from the clipper and tell the agent where the file is

## 2. Keep it in the repository

- [ ] 2.1 (agent) Copy the exported template to `docs/clipper/` after reading it for anything private, such as a vault name or a path; verify the file is valid JSON and contains the `sources` folder and no `radica_` properties
- [ ] 2.2 (agent) Add a short clipper section to the README (import the template, the `sources` folder, the reserved property names); verify `openspec validate source-capture --strict` and `openspec validate --specs` pass

## 3. Ship

- [ ] 3.1 (agent) Archive the change with `openspec archive`, after the (you) tasks pass and before merging; verify `openspec/specs/source-capture` exists and `openspec validate --specs` passes
- [ ] 3.2 (agent) Open a pull request that says `Fixes #30` and links the change; verify the pull request is created
