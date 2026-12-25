Each task says who does it: (you) in Xcode, the Simulator or on the phone, (agent) the coding agent from the command line. After a change to the code, rebuild and run from Xcode before a (you) check.

## 1. Code

- [x] 1.1 (agent) Write and read `radica_source_id`, falling back to `radica_id`, and rename the Swift names to match; verify the unit tests pass with the new name and cover "Not yet renamed", "Both names present" and "Identity is kept"
- [x] 1.2 (agent) Make a note with only `radica_id` need processing, with or without highlights, and rename the line in place without touching `radica_processed`; verify unit tests cover every scenario of "The old property name is replaced", including Windows line endings and a quoted value, and that a copied pair with the old name still ends with two different ids
- [x] 1.3 (agent) Name `radica_source_id` in the README; verify `git grep radica_id` finds it only in the code and tests that handle the old name, and in the specs

## 2. On the iPhone

Skipped on 2026-12-25 at the developer's request: a small change, covered by unit tests. Neither check was run.

- [ ] 2.1 (you) Before installing the new build, note the `radica_id` value of one processed source. Run the new build, wait at least 3 minutes, return to the app, and check in Obsidian that the property is now `radica_source_id` with the same value and nothing else in the note changed
- [ ] 2.2 (you) Clip and highlight a new page, wait at least 3 minutes, return to the app, and check that the note gains `radica_source_id` and no `radica_id`

## 3. Ship

- [x] 3.1 (agent) Archive the change with `openspec archive`, after the (you) tasks pass and before merging; verify `openspec validate --specs` passes
