# Radica

A native iPhone app for building an Italian vocabulary from real reading. Mac and iPad are planned later.

<img src="docs/word-card.png" alt="A word card showing the Italian noun radice, its pronunciation and its definition" width="280">

## Status

Early development. The app shows word cards for a few built-in sample words, swiped left and right.

Planned next: a detail view for each word and a Lock Screen widget. Later: saving words from your own reading and reviewing them with spaced repetition.

## Requirements

- Xcode 27.3
- To run the app: an iPhone or Simulator with iOS 27.0 or later
- To run the unit tests: a Simulator with iOS 27.3 or later

## Build and test

From the repository root:

```sh
xcodebuild build -project Radica/Radica.xcodeproj -scheme Radica -destination 'generic/platform=iOS Simulator'
```

```sh
xcodebuild test -project Radica/Radica.xcodeproj -scheme Radica -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:RadicaTests
```

To run on your own iPhone, open `Radica/Radica.xcodeproj` in Xcode and choose your signing team. You may also need to change the bundle identifier.

## Layout

| Path | Contents |
| --- | --- |
| `Radica/Radica/` | App code |
| `Radica/RadicaTests/` | Unit tests (Swift Testing) |
| `openspec/specs/` | What the app is required to do |
| `openspec/changes/` | Planned and completed changes |

Changes are planned with [OpenSpec](https://github.com/Fission-AI/OpenSpec) before they are built.

## Credits

The word cards use [Instrument Serif](https://github.com/Instrument/instrument-serif), under the [SIL Open Font License](Radica/Radica/Fonts/OFL.txt).

## License

© 2026 Nick Gracilla. All rights reserved. The source is public to share how the app is built. Instrument Serif is under its own [SIL Open Font License](Radica/Radica/Fonts/OFL.txt).
