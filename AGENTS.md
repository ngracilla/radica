# Radica

Native SwiftUI iPhone app (Mac and iPad later) for building an Italian lexicon from real reading. Changes are planned with OpenSpec in `openspec/`.

## Commands (run from the repository root)

Build:

    xcodebuild build -project Radica/Radica.xcodeproj -scheme Radica -destination 'generic/platform=iOS Simulator'

Unit tests:

    xcodebuild test -project Radica/Radica.xcodeproj -scheme Radica -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:RadicaTests

Running on the iPhone is done from Xcode.

## Layout

- `Radica/Radica/`: app code
- `Radica/RadicaTests/`: unit tests (Swift Testing)
- `Radica/RadicaUITests/`: UI tests (template only, not part of the test command)
- `Radica/Radica.xcodeproj/project.xcproj`: project settings

## Conventions

- The project uses folder-based file groups: add source files to the folders above, without editing the project file.
- The app target isolates to the main actor by default.
- Change signing, targets and capabilities in Xcode.
- The repository is public. `docs/context/` is private and ignored; keep its contents out of tracked files.

## Workflow

These rules apply to any coding agent.

- The backlog is in GitHub Issues. An issue says what and why, an OpenSpec change in `openspec/changes/` says how, and a pull request implements it.
- Do the tasks marked (agent) in the change's `tasks.md` and stop at those marked (you). Mark a task done only when its check has passed.
- Commit or push only when asked. Work on a branch: `main` takes changes only through pull requests.
- A pull request body links the change folder and says `Fixes #N`, or `Refs #N` if part of the issue stays open. Copilot review is not automatic: the developer turns it on for a pull request when wanted, so do not wait for it or request it.
- A change takes two pull requests: one that plans it (the artifacts in `openspec/changes/`), and one that builds it. The build pull request archives the change: the last (agent) task in `tasks.md` is to run `openspec archive`, after the (you) checks pass and before merging. Never archive after merging.
- A branch name says its stage: `<change>-plan` for the planning pull request and `<change>-build` for the build pull request, such as `source-capture-plan` and `source-capture-build`. Never rename a branch that has an open pull request: GitHub closes the pull request.
- Merging is the developer's decision: merge only when asked.
