Each task says who does it: (you) in Xcode, the Simulator or on the phone, (Claude) from the command line.

## 1. Word data

- [x] 1.1 (Claude) Add the `Word` type and 5 to 10 sample words in `Radica/Radica/`, covering the cases in the "Sample words" requirement; verify the build command in `CLAUDE.md` succeeds
- [x] 1.2 (Claude) Add Instrument Serif and its `OFL.txt` from the Google Fonts repository to `Radica/Radica/Fonts/` and register it at launch; verify a unit test loads the font by name
- [x] 1.3 (Claude) Add tests in `Radica/RadicaTests/` for unique ids, the required coverage, gender on every noun and the part-of-speech label; verify the unit test command passes

## 2. Card and paging

- [x] 2.1 (Claude) Add the word card view (top and bottom groups, fonts, colors, long-lemma scaling, vertical scrolling, omitted pronunciation) with previews; verify the build succeeds
- [x] 2.2 (Claude) Make `ContentView` a horizontal pager of cards, forced dark, with the debug `-startWord` argument; verify the build and unit tests pass

## 3. Verify on the Simulator

- [x] 3.1 (Claude) On the iOS 27.3 iPhone 17 simulator, launch and screenshot a noun, the longest word and the word without pronunciation, with the system appearance set to light; check the card scenarios, including the typeface, in the screenshots
- [x] 3.2 (Claude) Repeat for the longest word and longest definition at the largest accessibility text size and confirm nothing is clipped, then restore the text size and appearance
- [x] 3.3 (you) In the Simulator, swipe through all cards, check both ends, and scroll a card at the largest text size

## 4. Verify on the iPhone

- [x] 4.1 (you) Run on the iPhone from Xcode; check the type and layout, swiping, and that it opens with Airplane Mode on
- [x] 4.2 (you) Read through the sample words and report any wrong definition or pronunciation
- [x] 4.3 (both) Claude applies your adjustments and reruns the unit tests; you run again and confirm
