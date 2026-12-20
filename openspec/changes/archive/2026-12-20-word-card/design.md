## Context

The app is one `ContentView` showing a serif greeting. The app target isolates to the main actor by default, the minimum iOS version is 27.0, and the iPhone allows portrait and landscape. Source files added to the existing folders join the build without project edits.

## Goals / Non-Goals

**Goals:**
- A word type that later screens and a widget can read without change to how it is identified.
- Card layout that can be checked from the command line with `simctl` screenshots.

**Non-Goals:**
- Storage, a repository or provider abstraction, and a shared design-system layer. They wait for a second user.
- Layouts designed for iPad or Mac.

## Decisions

- **`Word` is a `nonisolated`, `Sendable` value type.** Fields: stable string `id`, `lemma`, `partOfSpeech` (enum), optional `gender`, optional `ipa`, `definition` (Italian). The part-of-speech label is the Italian abbreviation (for example "agg.", "s.f."). `nonisolated` lets tests and a later widget use it off the main actor. Examples, forms and origin are added by the change that displays them, rather than guessed now.
- **Sample words are a static array in Swift.** Alternative: a bundled JSON file, which adds decoding and error handling for data that will be replaced.
- **Instrument Serif, regular weight, for the lemma and definition; SF Pro for the rest.** The font file and its `OFL.txt` go in `Radica/Radica/Fonts/`, so the folder-based group bundles them. It is registered at launch with Core Text, because listing it under `UIAppFonts` would mean changing the project's Info.plist settings. Sizes use `Font.custom(_:size:relativeTo:)` so Dynamic Type applies. Alternative: New York, which needs no file but loses the look chosen in the design exploration.
- **Colors:** background `#14211C`, text `#F1EFE6`, secondary `#A9BDB2`, defined with the card view.
- **Two groups pushed apart** inside a container at least as tall as the screen, so they sit at top and bottom when content is short and scroll as one when it is tall.
- **Long lemmas** use one line with a minimum scale factor, so a word is never broken in the middle. The base size is large (about 100 pt), so the minimum factor must allow about a quarter of it.
- **Paging** is a horizontal `ScrollView` with paging behavior, one container-width card per word, each card scrolling vertically when needed. Alternative: `TabView` in page style, which gives less control over position. Vertical paging was rejected because it competes with scrolling inside a tall card.
- **Forced dark** with `.preferredColorScheme(.dark)` at the root.
- **Debug-only launch argument `-startWord <id>`** opens the pager on a given word, because `simctl` cannot swipe. An unknown or missing id opens the first word.

## Risks / Trade-offs

- [Hand-written IPA or definitions may be wrong] → The developer reads through the sample words; they are placeholders.
- [A long lemma shrinks to about a quarter of the base size and loses the poster effect] → Accepted when choosing this direction; it stays whole.
- [A font that fails to register falls back to the system font without an error] → A unit test loads it by name.
- [Swiping cannot be checked from the command line] → The developer checks it on the Simulator and iPhone.
