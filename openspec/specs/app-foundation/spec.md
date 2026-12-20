# app-foundation Specification

## Purpose

Guarantees that Radica can be built, tested and run from this repository, so that feature changes start from a working environment.

## Requirements

### Requirement: Builds from the command line
The project SHALL build for an iOS Simulator from the command line without opening Xcode.

#### Scenario: Command-line build
- **WHEN** the documented build command is run in the repository
- **THEN** the build succeeds

### Requirement: Tests run from the command line
The project SHALL contain at least one automated test that runs from the command line.

#### Scenario: Command-line test
- **WHEN** the documented test command is run
- **THEN** the tests run and pass

### Requirement: Launches in the Simulator
The app SHALL launch in an iOS Simulator and show a screen with the app name.

#### Scenario: Simulator launch
- **WHEN** the app is installed and launched in a simulator
- **THEN** a screen showing "Radica" appears

### Requirement: Runs on an iPhone
The app SHALL install and launch on a physical iPhone signed with the developer's own Apple Account.

#### Scenario: Device launch
- **WHEN** the developer runs the app from Xcode with their iPhone selected
- **THEN** the app launches on the phone and shows the same screen

### Requirement: Outside edits reach Xcode
Source changes made outside Xcode SHALL be included in the next build without manual project edits.

#### Scenario: Edit from another editor
- **WHEN** the screen text is changed outside Xcode and the app is run again from Xcode
- **THEN** the new text appears
