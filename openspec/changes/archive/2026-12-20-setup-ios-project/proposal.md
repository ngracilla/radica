## Why

Radica has no Xcode project yet, and this is the first iOS app built here with OpenSpec. Before any feature work, we need proof that a change made with Claude Code in this repo builds, opens in Xcode and runs on a real iPhone.

## What Changes

- Set up Xcode: Apple Account, current iOS simulator runtime, a connected iPhone with Developer Mode.
- Add a blank SwiftUI iPhone app, named Radica, with one test.
- Ignore Xcode's per-user and build files in git.
- Record build and test commands in `CLAUDE.md`, and iOS project context in `openspec/config.yaml`.

Not included: the widget, the word card, custom fonts, iCloud, vault access.

## Capabilities

### New Capabilities
- `app-foundation`: the app builds, passes its tests and launches on the Simulator and an iPhone.

### Modified Capabilities

None.

## Impact

- New Xcode project under `Radica/`.
- New `CLAUDE.md`; updated `.gitignore` and `openspec/config.yaml`.
- Uses a free Apple Account (Personal Team). No paid membership is needed.
