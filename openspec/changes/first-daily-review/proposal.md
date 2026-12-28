## Why

Radica saves the meanings the user chooses, but nothing helps the user remember them. A small daily review is the first step, and using it will show what review needs next. Issue #127 Spec: first daily review.

## What Changes

- Each saved meaning gets a lasting id in its word file, including the meanings already saved.
- A review button on the main screen shows how many words are waiting. A review shows one of the user's sentences with the word marked; the user recalls the meaning, reveals it, and answers Don't know, Hard, Easy or Know.
- Each answer is added as one line to a new file, `reviews.jsonl`, at the top of the vault. Radica keeps no other record of reviews.
- FSRS calculates from that file when each meaning is due, as decided in Issue #15 Decide: Swift FSRS package and version.
- At most 10 meanings are new each day. The day changes at 4 in the morning, local time.
- The app gains its first package, `swift-fsrs` 6.0.0.

Not in this change: fill the gap, levels, browsing, goals, reminders, undoing an answer, showing a word's senses together, and combining histories from more than one device. Issue #25 Spec: review-session keeps the full scope.

## Capabilities

### New Capabilities
- `review-history`: the file that records every answer, what is written to it, and how it is protected
- `daily-review`: which meanings are due, the daily limit, and the review screen

### Modified Capabilities
- `word-files`: each meaning with a sentence gets a lasting id in its file

## Impact

- **Code:** the word file layout and store, a new `Review` folder, and a button on the main screen
- **Dependency:** `swift-fsrs` 6.0.0 (MIT), added in Xcode and pinned to that version. The first build needs a network connection to download it
- **Vault:** one id is written into each saved meaning the first time this version runs, and `reviews.jsonl` is created
- **Docs:** `README.md`, `docs/data-model.md` and `docs/setup.md`
