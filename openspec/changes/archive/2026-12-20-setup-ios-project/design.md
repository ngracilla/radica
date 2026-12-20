## Context

As of 2026-12-20 the Mac has Xcode 27.3 and OpenSpec 1.13.0. Simulator runtimes go up to iOS 26.5 while the SDK is iOS 27.3, there is no code signing identity and no iPhone is connected. The developer is new to Xcode. The repository is public.

## Goals / Non-Goals

**Goals:**
- A repeatable loop: edit here, build and test from the command line, run from Xcode.
- A layout that later accepts a widget target, and Mac and iPad destinations.

**Non-Goals:**
- Any product UI, continuous integration, or TestFlight.

## Decisions

- **Create the project in Xcode's New Project screen.** It teaches the tool and needs no extra dependency. Alternative: generate it with XcodeGen or Tuist, which is not installed and adds a layer to learn.
- **iOS App template, SwiftUI, Swift Testing, iPhone only.** Saved at the repository root (giving `Radica/Radica.xcodeproj`), with Xcode's "Create Git repository" unchecked. Mac and iPad are added to the same target later.
- **Bundle id `com.ngracilla.radica`.**
- **Folder-based file groups** (the Xcode default for new projects), so files added outside Xcode appear without editing the project file. To be confirmed by the outside-edit scenario.
- **Minimum iOS version** is the major version on the developer's iPhone, set when the phone is first connected.
- **Free Personal Team** for signing.

## Risks / Trade-offs

- [Personal Team installs expire after 7 days] → Reinstall from Xcode; enroll when it gets in the way.
- [The signing team ID is written into the project file in a public repo] → Accepted: it is an identifier, not a credential.
- [The simulator download is large and slow] → Start it first.
- [A Personal Team may refuse the bundle id] → Choose another id and update this design.
