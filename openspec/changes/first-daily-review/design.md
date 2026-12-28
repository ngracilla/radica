## Context

See proposal.md for the motivation. What shapes the approach:

- `WordFilesModel` reads `words` on each scan, and `WordFileStore.save` writes a choice under a lock, applying it again if the file changed. `WordFileLayout` edits only the lines it needs, and already ignores a block id at the end of a definition when it reads the text.
- `VaultFiles` has coordinated reading, creating and replacing. It lists only `.md` files, so `reviews.jsonl` is not taken for a note.
- `docs/data-model.md` describes the history file, its schema and the ids. Much of it is marked proposed; this change settles the parts below.
- The app has no packages yet. Its target isolates to the main actor by default.

## Goals / Non-Goals

**Goals:**
- Losing the app, or a write that stops half way, never loses an answer
- The FSRS package is used in one file only, so it can be replaced

**Non-Goals:**
- Combining two iCloud versions of the history (Issue #33 Spec: device-identity-and-sync). Only the iPhone writes it for now
- Asking the user about ids that cannot be put back
- Copying schema files into the vault

## Decisions

### One step gives out ids, after a scan
When every word file and the history have been read, one step finds the meanings without an id, adds a `sense` line for each to the history, and then writes the ids into the word files. Choosing a meaning stays as it is; the scan that follows a choice gives the new meaning its id.

- **History first:** if the app stops between the two writes, the next scan finds an unused `sense` line for that word with the same definition and uses its id. It also means that ids without a history file can only be a missing history, which is how the app tells that apart from first use.
- **Putting an id back** uses the same rule: the same `radica_word_id`, exactly the same definition, and an id that no file has. Matching by sentence was rejected: when the user changes a sentence's meaning in the app, the new meaning would wrongly take over the old one's history.
- An id in a file without a `sense` line gets one, so a history started again is complete.
- Meanings are taken in the order their files last changed, oldest first. The order of the `sense` lines is then the order in which new meanings are offered.
- A definition that already ends with a block id the user made uses that as its id, and only a `sense` line is added. Two ids on one line were rejected: Obsidian would show the first as text, and earlier versions of the app would read it as part of the definition. If another meaning has the same id, the rule for copied ids applies.
- Only ids in Radica's own form, `s-` and six characters, count as a sign that a history is missing.
- The writes use the same lock and "apply again if it changed" as a choice.

*Alternative:* give the id in `WordFileStore.save`. Rejected because existing files need the scan step anyway, and choosing would then depend on the history being available.

### The schema, settled
`review-schema-1` in `docs/data-model.md` changes before anything is written with it:

| Type | Fields besides the common ones |
| --- | --- |
| `review` | `sense`, `rating` (`again`, `hard`, `good`, `easy`), `exercise` (`meaning`) |
| `sense` | `sense`, `word`, `definition`; the planned `block` is dropped, because not every sentence has one |
| `scheduler` (new) | `fsrs`, `weights`, `retention`, `learning_steps`, `relearning_steps`, `day_start`: what the due dates are calculated with |

`at` has milliseconds, so two quick answers keep their order. `device` is a random id kept on the device; a reinstalled app gets a new one, which does no harm.

### Adding a line
A coordinated write adds to the end of the file, with a line break first if the last line has none. The existing text is not written again, so a failure can damage only the new line, which reading then skips. The app shows the next review only after the write has succeeded.

### Scheduling by replaying
`ReviewSchedule` is a pure function: history lines in, the state and due time of each meaning out. It runs the answers of each meaning through FSRS in order of `at`, then `id`. Nothing is cached; a few thousand answers are quick to replay.

Settings: the FSRS-6 weights named explicitly, 90% recall, no random variation, steps of 1 and 10 minutes, relearning after 10 minutes.

### Days
The package counts days by midnight UTC, so it is given days that Radica has counted, not the real times.

- **The day of an answer** is a day number: the local time from the offset in `at`, minus 4 hours.
- **What the package gets** is a running count for each meaning. Each answer adds the difference between its day and the day of the answer before it, or nothing when that is negative, as after travel to the west. The count is passed in as noon UTC of that day, so the package sees the same whole days.
- **An interval in days** is added to the answer's own day, not to the running count. The meaning is due from 4:00 local time that day.
- **An interval in minutes** is added to the real time of the answer.

For example, answers at 05:00 on 28 December in Sydney, 23:00 on 27 December in Los Angeles and 04:05 on 28 December in Los Angeles are 0 and then 1 day apart.

*Alternative:* pass moved times that are never earlier than the one before. Rejected, because after travel to the west it can hide a change of day and make a meaning due a day late.

*Alternative:* wait for the package to make the day configurable (its pull request 37). Rejected, because it is not merged and counting the days takes a few lines.

### The queue
In order: repeated within minutes and now due, then due by day with the longest overdue first, then new ones up to what is left of the 10. When only meanings due within the next 20 minutes are left, they are shown early, so that a review can be finished in one go. The queue is worked out again after each answer, so nothing about a review in progress has to be saved.

The limit counts meanings, not words: each has its own schedule, and that is what takes time.

### Screens
A button at the top left of the main screen, opposite the folder button, opens the review as a full screen in the colours of the cards. Its text is in English, like the app's other messages; the word, its grammar and its definition are in Italian as on the cards. The number of earlier answers chooses the sentence, so it changes each time without being stored.

### The package
It is added in Xcode, by the developer, with the exact version 6.0.0, since `AGENTS.md` keeps target changes in Xcode. `Package.resolved` is committed. Only `Review/Scheduler.swift` imports it, because its type names (`Card`, `Rating`) are general.

## Risks / Trade-offs

- [The id could show as text in the callout box in Obsidian] → Checked by hand on 2026-12-28: an id at the end of a definition does not show in reading view
- [The first run writes into every word file] → Only the end of the definition line changes, tests compare the rest, and a file that changed meanwhile is read again
- [Rewriting a definition and deleting its id loses its schedule] → The old lines stay in the history; `docs/setup.md` says to leave the id
- [A mistaken tap cannot be undone] → The next answer corrects the schedule; undo can follow if it is missed
- [The new file times change the order of cards for words no longer highlighted] → Happens once, and only the order changes
- [A line added while iCloud brings another version] → Only one device writes for now; see Issue #33

## Migration Plan

Nothing to convert. Going back to an earlier version is safe: it ignores the one id at the end of a definition, and the history file.
