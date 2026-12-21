Each task says who does it: (you) in Obsidian or the browser, (agent) the coding agent from the command line.

## 1. Check the clipper

- [x] 1.1 (you) Clip a page that has highlighted words with the default template, and check that the note is in `sources`, has `title`, `source` and `created`, shows each highlight as `==text==` in its sentence, and has no `radica_processed` or `radica_id`
- [x] 1.2 (you) Clip a page without highlights and check that the body has no `==`, and do the same on the iPhone if the clipper is used there

## 2. Document it

- [x] 2.1 (agent) Add a short clipper section to the README (use the default template, set its note location to `sources`, the reserved property names `radica_processed` and `radica_id`); verify `openspec validate source-capture --strict` and `openspec validate --specs` pass

## 3. Ship

- [x] 3.1 (agent) Archive the change with `openspec archive`, after the (you) tasks pass and before merging; verify `openspec/specs/source-capture` exists and `openspec validate --specs` passes
- [x] 3.2 (agent) Open a pull request that says `Fixes #30` and links the change; verify the pull request is created
