Each task says who does it: (you) in Xcode or on the phone, (Claude) from the command line.

## 1. Set up Xcode

- [x] 1.1 (you) Download a current iOS simulator runtime in Xcode > Settings > Components
- [x] 1.2 (you) Add your Apple Account in Xcode > Settings > Accounts
- [x] 1.3 (you) Connect the iPhone, trust the Mac, turn on Developer Mode

## 2. Create the project

- [x] 2.1 (you) File > New > Project > iOS > App: name Radica, Personal Team, organization identifier com.ngracilla, SwiftUI, Swift Testing, no storage; save at the repository root with "Create Git repository" unchecked
- [x] 2.2 (you) Confirm the bundle id, limit the destination to iPhone, set the minimum iOS version to the phone's major version
- [x] 2.3 (Claude) Add Xcode per-user and build files to `.gitignore`
- [x] 2.4 (Claude) Replace the template screen with one that shows "Radica"

## 3. Verify the loop

- [x] 3.1 (Claude) Build for a simulator from the command line
- [x] 3.2 (Claude) Add one test and run it from the command line
- [x] 3.3 (Claude) Launch in a simulator and check a screenshot
- [x] 3.4 (you) Run on the iPhone from Xcode; trust the developer certificate if asked
- [x] 3.5 (both) Claude changes the screen text; you run again and confirm it appears

## 4. Record what we learned

- [x] 4.1 (Claude) Write `CLAUDE.md` with build and test commands and conventions
- [x] 4.2 (Claude) Add iOS project context to `openspec/config.yaml`
