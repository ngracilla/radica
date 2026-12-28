# Setup and development

How to connect Radica to your vault, build it and work on it. For what the app is for, see the [README](../README.md).

## Vault setup

Radica reads and writes an Obsidian vault as a plain folder in iCloud Drive. Obsidian Sync is not supported. On each device (iPhone, and later Mac and iPad):

1. Keep the vault in iCloud Drive, in the `Obsidian` folder.
2. Turn on **Keep Downloaded** for the vault folder: in the Files app on iPhone or iPad, touch and hold the folder; in Finder on Mac, Control-click it.
3. Allow cellular data for iCloud Drive: Settings > your name > iCloud > Drive, or Settings > Cellular > iCloud Drive. Without it, changes made away from Wi-Fi stay on the phone.
4. In the app, tap the folder button on the cards and choose the vault folder once.

Radica writes only to `sources` and `words`. If a note changes in Obsidian while Radica is about to save it, Radica does not overwrite it: it reads the note again before it writes. A write that Obsidian makes after Radica has saved is not detected.

## Web Clipper setup

Radica finds the words you highlight in pages clipped into the vault. Use the Obsidian Web Clipper's default template and change one setting:

1. Set the template's note location to `sources`, a folder at the top of the vault. Clipped notes stay there; Radica never moves them.
2. Highlight words on the page before clipping. The clipper keeps them in the note as `==word==`, and each highlight is read as a word or expression to learn.

To highlight in Obsidian on the phone, add the highlight command to the mobile toolbar: Settings → Mobile → Configure mobile toolbar, then add **Toggle highlight**. Selecting text and tapping it wraps the text in `==…==`. Typing the `==` marks by hand works too.

Radica saves the meanings chosen in the app in a second folder, `words`, with one note for each word. It makes the folder when it is first needed. The notes can be edited and renamed in Obsidian; `radica_word_id` has to stay, because Radica ignores notes in `words` without it.

The clipper's other properties (`title`, `source`, `created`, `author`, `published`, `description`, tags) are kept as they are. Two property names are reserved for Radica, which adds them to a note when it has processed it: `radica_processed` and `radica_source_id`. Do not add them to the template.

## Dictionary data

Radica looks up the words you highlight in a dictionary file that is part of the app. The file is generated, not stored in Git: a script builds it from two public downloads.

| Source | Used for | Licence |
| --- | --- | --- |
| [Italian Wiktionary](https://it.wiktionary.org), through the extract at [kaikki.org](https://kaikki.org/dictionary/rawdata.html) | entries, definitions, forms, origin | CC BY-SA |
| [Morph-it!](https://docs.sslmit.unibo.it/doku.php?id=resources:morph-it) | more written forms of words | CC BY-SA 2.0 or LGPL |

Both licences ask for credit, and CC BY-SA also asks that changes to the data are shared under the same licence. The generated file is such a change, so sharing it needs the same credit and licence.

To build the file, run from the repository root (needs Python 3 and about 100 MB of space; the first run downloads about 50 MB into `scripts/.cache`):

    python3 scripts/build-dictionary.py

It writes `Radica/Radica/Dictionary/dictionary.sqlite`, which Xcode includes in the app. Without the file the app still builds and runs, lists your highlights, and says the dictionary is not installed. Build it again after the script changes.

A word that Wiktionary lists without a definition is kept, and the app says it has no definition.

### Checking the dictionary

The script has tests of its own, built from a few invented entries:

    python3 -m unittest discover -s scripts

After building the dictionary, check it:

    python3 scripts/check-dictionary.py

This checks a few named words, then measures how often the right entry is listed, and listed first, for the words of two annotated Italian texts. It fails if a figure falls below the lowest accepted one, which is written in the script. The first run downloads the texts into `scripts/.cache`:

| Text | Licence |
| --- | --- |
| [UD Italian ISDT](https://github.com/UniversalDependencies/UD_Italian-ISDT) | CC BY-NC-SA 3.0, non-commercial |
| [UD Italian PUD](https://github.com/UniversalDependencies/UD_Italian-PUD) | CC BY-SA 3.0 |

They are used only for measuring. Neither is part of the app or stored in Git.

## Requirements

- Xcode 27.3
- To run the app: an iPhone or Simulator with iOS 27.0 or later
- Python 3, to build the dictionary file (see Dictionary data)
- To run the unit tests: a Simulator with iOS 27.3 or later

## Build and test

From the repository root, first build the dictionary file once (see Dictionary data). The app builds without it but shows no word data.

```sh
xcodebuild build -project Radica/Radica.xcodeproj -scheme Radica -destination 'generic/platform=iOS Simulator'
```

```sh
xcodebuild test -project Radica/Radica.xcodeproj -scheme Radica -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:RadicaTests
```

To run on your own iPhone, open `Radica/Radica.xcodeproj` in Xcode and choose your signing team. You may also need to change the bundle identifier.

## Continuous integration

GitHub Actions runs two checks on every pull request, from [`.github/workflows/ci.yml`](../.github/workflows/ci.yml): the dictionary script tests, and the build and unit tests on an iOS Simulator. The runner has no iOS 27.3 Simulator, so the workflow builds for iOS 27.0. The dictionary file is not built there, and the dictionary is not checked.

## Layout

| Path | Contents |
| --- | --- |
| `Radica/Radica/` | App code |
| `Radica/RadicaTests/` | Unit tests (Swift Testing) |
| `Radica/Radica/Dictionary/` | Dictionary reader, word resolution and the dictionary schema; the generated file `dictionary.sqlite` goes here |
| `scripts/` | `build-dictionary.py`, which builds the dictionary file |
| `openspec/specs/` | What the app is required to do |
| `openspec/changes/` | Planned and completed changes |

Changes are planned with [OpenSpec](https://github.com/Fission-AI/OpenSpec) before they are built.
