# Data model

What Radica stores, where, and how the parts refer to each other. Items marked **(proposed)** have not been confirmed. Open questions are listed at the end.

Only source notes are built today. Word files, reviews and levels are planned.

## Things

| Thing | What it is | Identified by |
| --- | --- | --- |
| Source note | A page or text you read, in `sources/` | `radica_source_id` |
| Highlight | A word or expression marked `==like this==` in a source note | source id, block id, text, and which occurrence in the paragraph |
| Word file | Everything Radica knows about one word | `radica_word_id` |
| Sense | One meaning of a word | its own id, given when you first meet the sense |
| Encounter | A sentence where you met a sense | the highlight it came from, when the highlight has an identity (see below) |
| Review | One answer you gave about one sense | its own id |

A highlight has an identity only when its note has a `radica_source_id` and its paragraph has a block id. Highlights in lists, quotes, headings and tables never get a block id. How to identify an encounter from such a highlight is an open question.

A word has one file. A word file has one or more senses. A sense you have met has one or more encounters.

## Vault layout

    sources/           what you read
    words/             one file per word
    words/archive/     words you no longer review
    reviews.jsonl      every review result (name and place proposed)

## Source note (built)

| Property | Written by | Meaning |
| --- | --- | --- |
| `title`, `source`, `created` | Web Clipper | where the text came from |
| `radica_source_id` | Radica | the note's id |
| `radica_processed` | Radica | when Radica last marked the note |

Radica also adds a block id, such as `^k3x9fa`, to each plain paragraph that has a highlight. Highlights in lists, quotes and tables get no block id, so an encounter links to the whole note.

## Word file (planned)

The word file is where a word's data is stored. Radica looks up the dictionary only when it creates the file, and reads the file from then on. Later changes to the dictionary do not reach existing files.

- Every highlighted word gets a file. A word the dictionary does not confirm or cannot find is tagged for you to check.
- The file holds every sense. Senses you have met come first. The others are in a section that can be folded closed.
- Senses can be read in full on the card. Only senses you have met are reviewed.
- Radica writes the file and you may edit it. Radica adds to it, and may move a sense into the met section, but does not rewrite text **(proposed)**.
- A word that is both a verb and a noun has two files, such as `potere.md` and `potere (s.).md` **(proposed)**.

Frontmatter:

| Property | Meaning |
| --- | --- |
| `radica_word_id` | the file's id |
| `lemma` | the dictionary form |
| `part_of_speech`, `gender` | grammar |
| `radica_strength` | how well you know the word **(name proposed)** |
| `tags` | `radica/review` when you should check the file **(name proposed)** |

Word files are plain Markdown and contain no HTML.

### Layout

Checked in Obsidian on the Mac, in reading and source view, and on the iPhone. Editing a file, and a file with several met senses, have not been tried.

```markdown
---
radica_word_id: ...
lemma: decollare
part_of_speech: verb
radica_strength: learning
---
## Significati

### Senso 1
Di un aereo: alzarsi in volo. ^s-4kd9

- "L'aereo **decolla** alle nove." [[Viaggio di prova#^k3x9fa|Viaggio di prova]]

> [!note]- Altri significati
> - Di un progetto: cominciare ad avere successo.
```

- The sense id is an Obsidian block id at the end of the definition. Reading view hides it.
- Every link has a readable label.
- The other senses are in a callout that starts folded.
- The property names are not settled yet.

### Archived words

Moving a file to `words/archive/` stops its reviews. The file can still be read. If you highlight the word again, Radica moves it back to `words/` and tags it for you to check.

## Reviews (planned)

Only senses you have met are reviewed. Each sense has its own schedule. A review shows the sense with the context you met it in, and a new sense is shown next to the senses you already know.

Every result is saved as one line in one file, `reviews.jsonl`. Lines are added and never changed.

    {"id":"...","sense":"s-4kd9","at":"2026-12-25T11:04:00+01:00","rating":"good","exercise":"cloze","device":"iphone"}

If two devices add lines before syncing, iCloud keeps two versions of the file. Radica combines them and uses each review id once. Anything else that writes the file, such as a future Obsidian plugin, has to do the same.

Radica calculates the next review date with FSRS from the saved results. The result depends on the order of the reviews, so every reader takes them in the order of `at`, compared as moments in time, and by review id when two are equal **(proposed)**. The FSRS version and settings are recorded with the history. With the same reviews, order, version and settings, every reader calculates the same dates.

### Exercises

Each sense starts with **meaning in context** and later moves to **fill the gap**. It keeps one schedule throughout.

| Exercise | You see | You do |
| --- | --- | --- |
| Meaning in context | a sentence with the word marked | recall what it means there |
| Fill the gap | the same sentence with the word left out | type the word |

A sense moves to fill the gap when both are true: Radica expects you to remember it for at least two weeks, and you have reviewed it at least three times. If you answer "Don't know" to a gap, it goes back to meaning in context.

Fill the gap has three steps, from easiest to hardest:

1. The letters of the word are shown in a scrambled order, and you type the word.
2. A space is shown for each letter, and you fill them in.
3. One blank is shown, and you type the word.

### Browsing

Besides review, you can scroll through your words whenever you like. Nothing is asked of you.

- Browsing does not change the schedule. Views are saved in the review history **(proposed)**.
- Highlighting a sense again in your reading makes it due right away **(proposed)**.

### Grades

| Button | FSRS grade |
| --- | --- |
| Don't know | Again |
| Hard | Hard |
| Easy | Good |
| Know | Easy |

## How well you know a word (planned)

Radica calculates a level for each sense from the review results and writes it into the word file. The word's level is the lowest level among the senses you have met. If the file and `reviews.jsonl` disagree, `reviews.jsonl` is correct and Radica updates the file.

## Open questions

- How an encounter is identified when its highlight has no identity, so that it is not added twice (Issue #57 Spec: block ids for highlights in lists, quotes and tables).
- Which frontmatter properties start with `radica_`. Today only some do.
- The names of the levels, and where one ends and the next begins. Proposed: new, learning, familiar, solid.
- When a sense moves from one fill-the-gap step to the next.
- Whether Radica checks what you type or you grade yourself, and how accents and phrases are treated.
- Whether to add other exercises, such as giving the word from its definition, or practising verb and noun forms.
- How a new encounter is matched to a sense (Issue #62 Spec: sense-selection). Until it is, an encounter has to be able to wait without a sense **(proposed)**.
- How each fact's origin is recorded in the word file (Issue #60 Spec: show the source of each word-data field on the card).
- Whether the word file needs a format version.

## Earlier plans this replaces

- Issue #33 Spec: device-identity-and-sync plans one review log per device. There is one log.
- Issue #55 Decide: where the review log is stored is answered here: in the vault.
