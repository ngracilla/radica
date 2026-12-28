## Purpose

Shows the user the words they are about to forget, in the sentences they met them in, a few minutes each day, so that words from their reading are remembered.

## ADDED Requirements

### Requirement: What is reviewed
A review SHALL include only meanings that the user chose, that have an id and that still have a sentence in their word file. Each meaning SHALL have its own schedule. A meaning whose word file or section is gone SHALL NOT be reviewed, and its history SHALL stay.

#### Scenario: Two meanings of one word
- **WHEN** a word has two meanings, each with a sentence
- **THEN** each is reviewed on its own schedule

#### Scenario: Source deleted
- **WHEN** a sentence's source is no longer in the vault
- **THEN** the meaning is still reviewed with the saved sentence

#### Scenario: Meaning deleted
- **WHEN** the user deletes a meaning from a word file
- **THEN** it is no longer reviewed

### Requirement: What is due
A meaning SHALL be due from the start of the day that FSRS gives for it. After an answer that FSRS repeats within minutes, it SHALL be due again at that time, and SHALL be shown early when nothing else is waiting. Meanings already reviewed SHALL come before new ones, the longest overdue first.

#### Scenario: Due today
- **WHEN** a meaning is due on a day
- **THEN** it is in the review from the start of that day, whatever the time of the last answer

#### Scenario: Missed days
- **WHEN** the user does not review for a week
- **THEN** everything that became due is waiting, and the late answers are scheduled as late

#### Scenario: Don't know
- **WHEN** the user answers Don't know
- **THEN** the meaning is shown again in the same review

### Requirement: The day
The day SHALL change at 4 in the morning in the time zone where each answer was given.

#### Scenario: After midnight
- **WHEN** the user answers at 23:58 and again at 00:02
- **THEN** both answers count as the same day

#### Scenario: Another time zone
- **WHEN** the user travels to another time zone between two answers
- **THEN** each answer counts on its own local day, and an earlier local day counts as no days passed

#### Scenario: Day change after travel to the west
- **WHEN** the user answers at 05:00 on 28 December in Sydney, at 23:00 on 27 December in Los Angeles, and at 04:05 on 28 December in Los Angeles
- **THEN** no day passes between the first two answers, and one day passes between the last two

### Requirement: New words each day
At most 10 meanings SHALL be new each day. A meaning is new until its first answer. New meanings SHALL come in the order they were saved. Reviews that are due SHALL NOT be limited.

#### Scenario: More than 10 new
- **WHEN** 25 meanings have never been reviewed
- **THEN** 10 are offered today, and the next 10 tomorrow

#### Scenario: Review continued later
- **WHEN** the user answers 4 new meanings, closes the app and returns the same day
- **THEN** at most 6 more new ones are offered

### Requirement: The review screen
A review SHALL first show one of the meaning's sentences with the word marked, and not the meaning. After the user reveals it, the screen SHALL show the dictionary form, the grammar and the definition, with the answers Don't know, Hard, Easy and Know. A meaning with several sentences SHALL show a different one each time in turn. Content SHALL be reachable at the largest text size.

#### Scenario: Before revealing
- **WHEN** a review is shown
- **THEN** the sentence is visible with the word marked, and neither the definition nor the answers are visible

#### Scenario: Answering
- **WHEN** the user reveals the meaning and answers
- **THEN** the answer is saved and the next one is shown

#### Scenario: Answer not saved
- **WHEN** the history cannot be written
- **THEN** the app says the answer was not saved, and the same review stays on screen

#### Scenario: Closing in the middle
- **WHEN** the user closes the review before the end
- **THEN** the answers given are kept, and the rest is still waiting

### Requirement: Starting a review
The main screen SHALL have a review button when there are word cards, with the number of meanings waiting. When nothing is due, the review screen SHALL say so and SHALL say when the next review is.

#### Scenario: Words waiting
- **WHEN** 3 reviewed meanings are due and 2 are new
- **THEN** the button shows 5

#### Scenario: Nothing due
- **WHEN** everything for today is answered
- **THEN** the button shows no number, and the review screen says that nothing is due and when the next review is

#### Scenario: Files not ready
- **WHEN** the word files or the history are still being read or downloaded
- **THEN** the review screen says so and offers nothing to answer
