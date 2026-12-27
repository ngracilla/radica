# Data model

What Radica stores, where, and how the parts refer to each other. Items marked **(proposed)** have not been confirmed. Open questions are listed at the end.

The handling of source contexts and a first version of word files are built today. The full word files, the queue for new senses, reviews and levels are planned.

A **highlighted sense** is a meaning that came from your own reading. A word's **other senses** are the rest that the dictionary lists.

## Things

A **source context** is a document you study from, such as a page saved by the Web Clipper into `sources/`.

```mermaid
erDiagram
    SOURCE_CONTEXT ||--o{ HIGHLIGHT : contains
    WORD_FILE ||--|{ SENSE : holds
    SENSE |o--o{ HIGHLIGHT : "is used in"
    SENSE ||--o{ REVIEW : "is answered in"

    SOURCE_CONTEXT {
        string radica_source_id
        datetime radica_processed
        string title
        string source
        list author
        date published
        date created
        string description
        list tags
    }
    HIGHLIGHT {
        string text
        string sentence
        string block_id_or_heading
        int occurrence
    }
    WORD_FILE {
        link radica_schema
        string radica_word_id
        string radica_strength
        string radica_part_of_speech_it
        string lemma
        string part_of_speech
        string gender
        string pronunciation "proposed"
        list auxiliary
        list tags
    }
    SENSE {
        string sense_id "created when you accept the sense"
        string definition
        string auxiliary "verbs, proposed"
        string level "highlighted senses only, proposed"
    }
    REVIEW {
        string schema
        string type
        string id
        string sense
        datetime at
        string rating
        string exercise
        string device
    }
```

A word has one file. The file holds all of the word's senses, and senses do not have files of their own. A highlight belongs to one sense, or to none while it waits for one. A waiting sentence is in the file's "Da controllare" section. The word file keeps a copy of each highlight's sentence with its sense, and a link back to the source context.

## From clipping to review

```mermaid
flowchart TD
    A[Clip a page with the Web Clipper] --> B[Source context saved in sources/]
    B --> C[Highlight a word, when clipping or later in Obsidian]
    C --> D[After 3 quiet minutes, Radica adds its ids]
    D --> E{Does the word have a file?}
    E -->|No| F[Radica creates it from the dictionary]
    E -->|Yes| G[Radica reads it]
    F --> H[Radica proposes a sense]
    G --> H
    H --> I{Is it already a highlighted sense?}
    I -->|Yes| J[Sentence is added to that sense]
    I -->|No| K[Queue for new senses]
    K --> L{You check it}
    L -->|Accept, pick another or write your own| P{Already a highlighted sense?}
    P -->|No| M[Radica creates the sense id]
    P -->|Yes| Q[Sentence is added under its existing id]
    Q --> O
    L -->|Discard| N[Not reviewed]
    M --> O[Ready for review]
    J --> O
```

Today Radica does the steps up to adding its ids, and only for paragraphs. You then choose each meaning yourself, as the first version of word files describes. The rest is planned.

A sentence that matches an already highlighted sense is added without asking you. If the match is wrong, you can move the sentence to another sense when it appears in review **(proposed)**. An archived word that you highlight again moves back to `words/` first.

## Vault layout

    sources/           what you read
    words/             one file per word
    words/archive/     words you no longer review
    schema/            the layouts of the files Radica writes (proposed)
    reviews.jsonl      review history (name and place proposed)

## Schemas (planned)

A schema says how a file Radica writes is laid out, so that a later version of Radica can still read an older file.

- Each layout has a name with a number, such as `word-schema-1`. A change that would stop Radica reading old files gets a new number, and the old schema stays.
- A word file names its layout in `radica_schema`, as a link: `"[[word-schema-1]]"`. Each line of `reviews.jsonl` names its own in `schema`.
- The master copy of each schema is in the repository. Radica writes a copy into `schema/` in the vault and overwrites any edits there **(proposed)**.
- A schema describes a layout but does not enforce it. Unit tests check that what Radica writes matches it.
- The schema file for word files is Markdown, because most of the layout is in the body of the file.

## Source contexts (built, except where marked)

| Property | Written by | Meaning |
| --- | --- | --- |
| `title` | Web Clipper | the page's title |
| `source` | Web Clipper | the page's address |
| `author` | Web Clipper | a list of authors |
| `published` | Web Clipper | when the page was published |
| `created` | Web Clipper | when the page was saved |
| `description` | Web Clipper | the page's summary; can be empty |
| `tags` | Web Clipper | a list; the default template adds `clippings` |
| `radica_source_id` | Radica | the source context's id |
| `radica_processed` | Radica | when Radica last marked it |

### Identifying a highlight

A highlight is identified by the source id, the place in the source context, the highlighted text, and which occurrence of that text it is in that place.

| Highlight in | Place | Status |
| --- | --- | --- |
| Paragraph | block id at the end of the last line | built |
| List item | block id at the end of the item | planned |
| Quote or table | block id on its own line after it, with a blank line on each side | planned |
| Heading | the heading's text | planned |
| Quote or table inside a list | the sentence | **(proposed)** |

The planned rows are Issue #57 Spec: block ids for highlights in lists, quotes and tables. Radica writes these ids into your source contexts, only where you have highlighted something. Links made by hand in Obsidian to a list item, a quote, a table and a highlighted heading were checked on the iPhone. Links opened from Radica have not been tried.

## First version of word files (built)

The MVP has a smaller word file (Issue #105 Spec: choose a word's meaning and save it to a word file). The sections after this one describe the full version, which comes later. The first version differs in these ways:

- A file is created only when you choose a meaning for a sentence, not for every highlighted word. This avoids files named after a wrong lookup. A sentence without a meaning is marked in the app and is not in any file.
- The file holds only the meanings you chose, with their sentences. Forms, origin and the dictionary's other senses stay in the app.
- It has only the Esempi callout box, with no sense ids, levels or tags.
- `radica_schema` is the plain text `word-schema-1`, because there is no schema file yet. The full version adds to these files.
- Links give the source's path from the top of the vault, such as `[[sources/Esempi di prova#^e2bbbb|Esempi di prova]]`.
- There is no queue and nothing is proposed: you choose each meaning.
- Every word file with a meaning has a card, even when its source is gone. A word without a chosen meaning has no card: it waits in the list "Needs a meaning" on the vault screen.

```markdown
---
radica_schema: word-schema-1
radica_word_id: k3x9fa2m
lemma: aggiornare
part_of_speech: verb
auxiliary:
  - avere
---
> [!abstract]+ Esempi
> ### Senso 1
> Rendere qualcosa attuale, con le novità.
>
> - "Devo **aggiornare** il telefono stasera." [[sources/Esempi di prova#^e2bbbb|Esempi di prova]]
```

A word the dictionary does not have has no `part_of_speech`. When you take its meaning from the word it comes from, the file names that word after `lemma`:

```markdown
lemma: corpicino
root: corpo
```

You may correct `root`. Radica then offers the definitions of the new root for the word's sentences. It changes `root` only when you choose a definition of another word you entered.

Radica finds a word's file by `lemma` and `part_of_speech`, so the file can be renamed. When you choose another meaning, a meaning left without sentences is removed only when its text is exactly one of the dictionary's definitions and nothing else is written under it. Radica never deletes a word file.

## Word files (planned)

The word file is where a word's data is stored. Radica looks up the dictionary only when it creates the file, and reads the file from then on. Later changes to the dictionary do not reach existing files.

- Every highlighted word gets a file. A word the dictionary does not confirm or cannot find still gets one, with the standard layout, no dictionary content, and a tag for you to check. Its sentence waits in "Da controllare".
- The file has one callout box for each tab in the app: Esempi, Forme, and Parole e origine.
- The file holds every sense and every verb form. Highlighted senses come first. The other senses are in a box that starts folded. Which verb forms the app shows is your choice (Issue #93 Choose which verb forms to see).
- Only highlighted senses are reviewed.
- Radica writes the file and you may edit it. Radica adds to it, and may move a sense into the highlighted section, but does not rewrite text **(proposed)**.
- Reflexive verbs have their own file: `lavare.md` and `lavarsi.md` are two words.
- A word that is both a verb and a noun has two files, such as `potere.md` and `potere (s.).md` **(proposed)**.

### Properties

Property names are in English. The prefix `radica_` marks what Radica controls: if you edit one of these, Radica overwrites it or links stop working. You may correct the others.

| Property | Controlled by | Meaning |
| --- | --- | --- |
| `radica_schema` | Radica | a link to the file that describes this file's layout |
| `radica_word_id` | Radica | the file's id |
| `radica_strength` | Radica | how well you know the word |
| `radica_part_of_speech_it` | Radica | the Italian abbreviation, such as `s.f.`, worked out from part of speech and gender |
| `lemma` | you may correct | the dictionary form |
| `root` | you may correct | the word this one comes from, when the dictionary does not have the word itself |
| `part_of_speech`, `gender` | you may correct | grammar, in English |
| `auxiliary` | you may correct | verbs only; a list, because some verbs take both `avere` and `essere` |
| `pronunciation` | you may correct | how the word is said, in IPA **(proposed)** |
| `tags` | shared with Obsidian | `radica/review` when the file needs your attention **(name proposed)** |

In the app, the Italian abbreviation is shown, and tapping it opens a fixed page that explains the abbreviations.

Sense details are not stored as properties **(proposed)**. Senses live in the body.

### Layout

Word files are plain Markdown and contain no HTML.

```markdown
---
radica_schema: "[[word-schema-1]]"
radica_word_id: ...
radica_strength: new
radica_part_of_speech_it: v.
lemma: aggiornare
part_of_speech: verb
auxiliary:
  - avere
pronunciation: /addʒorˈnare/
tags:
  - radica/review
---
## Da controllare

- "Domani **aggiorno** il gruppo." [[Esempi di prova#^e4dddd|Esempi di prova]]
  - Senso proposto: Informare qualcuno sulle novità.

> [!abstract]+ Esempi
> ### Senso 1
> Rendere qualcosa attuale, con le novità. ^s-2mf8
>
> - "Devo **aggiornare** il telefono stasera." [[Esempi di prova#^e2bbbb|Esempi di prova]]
>
> ### Senso 2
> Informare qualcuno sulle novità. ^s-9xt4
>
> - "Ti **aggiorno** domani sulla riunione." [[Esempi di prova#^e3cccc|Esempi di prova]]
>
> > [!note]- Altri significati
> > - Rimandare una riunione a un altro giorno.

> [!abstract]- Forme
> | persona | presente | imperfetto |
> | --- | --- | --- |
> | io | aggiorno | aggiornavo |
> | tu | aggiorni | aggiornavi |
>
> | forma | |
> | --- | --- |
> | part. passato | aggiornato |

> [!abstract]- Parole e origine
> **Origine:** ...
>
> **Parole vicine:** aggiornamento, giorno
```

The forms are shortened here.

- "Da controllare" holds the sentences whose sense you have not accepted, each with the proposed sense when there is one. It is there only when something is waiting. When you accept, the sentence moves under the sense.
- Esempi starts open. The other boxes start folded.
- Obsidian cannot link to a single line inside a callout box, so it cannot link to one sense. Radica reads the sense ids itself. Whether a sense id shows as text inside a box has not been checked on the iPhone.
- The sense id is written as an Obsidian block id at the end of the definition.
- Every link has a readable label.
- For a verb that takes both auxiliaries, each sense names its own, such as `(aus. essere)` before the definition **(proposed)**.
- Each sense's level is written before its definition **(proposed)**.

### Sense ids

Radica creates a sense id when you accept the sense in the queue. A sense that is still waiting has no id, and Radica recognises it by its highlight. A rejected proposal leaves nothing behind.

The other rules are all **(proposed)**:

- You never type an id.
- It is `s-` followed by six random letters and digits, such as `s-4kd9qx`.
- It is unique across the whole vault, because the review history refers to a sense by its id alone.
- It does not change when you edit the definition or move the section.
- It is never used again, even after its sense is removed.
- A sense has one id. Highlighting the same sense again adds a sentence to it.

### Lost sense ids

A sense id can be deleted by accident while editing. Radica notices and repairs it.

- When it can tell which section the id belonged to, from the sentence link or the definition, it puts the id back.
- When it cannot be sure, it asks you. Until you answer, that sense is not reviewed **(proposed)**.
- When you remove a whole sense, Radica stops reviewing it and keeps its history **(proposed)**.

To make repair possible, Radica records each newly accepted sense in the history file, with its word id, definition and source block **(proposed)**.

### Archived words

Moving a file to `words/archive/` stops its reviews. The file can still be read. If you highlight the word again, Radica moves it back to `words/` and tags it for you to check.

## New senses (planned)

Radica proposes which sense a sentence uses. You check it before it is reviewed.

```mermaid
flowchart TD
    A[You highlight a word] --> B[Radica proposes a sense]
    B --> C[Queue for new senses]
    C --> D{You check it}
    D -->|Accept| E[Review]
    D -->|Pick another sense| E
    D -->|Write your own| E
    D -->|Discard| F[Not reviewed]
```

- The queue is separate from review.
- An unchecked sense is never reviewed, however long it waits.
- A waiting sentence is in the "Da controllare" section of the word file.
- When no sense fits, the sentence waits without one. Radica does not write a definition itself and does not fall back to the first sense **(proposed)**.
- The queue also holds unconfirmed words and lost ids that Radica cannot repair **(proposed)**.

Apple's on-device language model is the candidate for proposing a sense (Issue #62 Spec: sense-selection). It has been tried only on a few easy, invented cases on a Mac.

## Reviews (planned)

Only highlighted senses that you have checked are reviewed. Each sense has its own schedule. A review shows the sense with the context it came from, and a new sense is shown next to the senses you already know.

Every result is saved as one line in one file, `reviews.jsonl`. Lines are added and never changed.

    {"schema":"review-schema-1","type":"review","id":"...","sense":"s-2mf8","at":"2026-12-25T11:04:00+01:00","rating":"good","exercise":"cloze","device":"iphone"}

If two devices add lines before syncing, iCloud keeps two versions of the file. Radica combines them and uses each id once. Anything else that writes the file, such as a future Obsidian plugin, has to do the same.

Radica calculates the next review date with FSRS from the saved results. The result depends on the order of the reviews, so every reader takes them in the order of `at`, compared as moments in time, and by id when two are equal **(proposed)**. The FSRS version and settings are recorded with the history. With the same reviews, order, version and settings, every reader calculates the same dates.

### Review schema

Every line of `reviews.jsonl` is one JSON object. Each line names its schema, because lines are never changed and two devices can run different versions of Radica. The `type` says what the line records.

In the vault this is `schema/review-schema-1.md`, a Markdown file holding the JSON Schema and the rules below, so that Obsidian can open it.

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "review-schema-1",
  "type": "object",
  "required": ["schema", "type", "id", "at", "device"],
  "properties": {
    "schema": { "const": "review-schema-1" },
    "type": { "enum": ["review", "sense"] },
    "id": { "type": "string", "description": "unique for each line" },
    "at": { "type": "string", "format": "date-time", "description": "with the time zone offset" },
    "device": { "type": "string" }
  },
  "oneOf": [
    {
      "properties": {
        "type": { "const": "review" },
        "sense": { "type": "string" },
        "rating": { "enum": ["again", "hard", "good", "easy"] },
        "exercise": { "enum": ["meaning", "cloze"] }
      },
      "required": ["sense", "rating", "exercise"]
    },
    {
      "properties": {
        "type": { "const": "sense" },
        "sense": { "type": "string" },
        "word": { "type": "string", "description": "radica_word_id" },
        "definition": { "type": "string" },
        "block": { "type": "string", "description": "the source block" }
      },
      "required": ["sense", "word", "definition", "block"]
    }
  ]
}
```

- `review` is one answer. `rating` is the FSRS grade. `meaning` is meaning in context, and `cloze` is fill the gap.
- `sense` records a newly accepted sense, so a lost sense id can be repaired **(proposed)**.
- Views from browsing need a third type, with fields that are not settled.
- A reader skips a line whose schema or type it does not know, and keeps it in the file **(proposed)**.
- The order of reviews and using each id once are rules above that the JSON Schema cannot express.
- The schema is written with the first work that adds a line to the file.

### Exercises

Each sense starts with **meaning in context** and later moves to **fill the gap**. It keeps one schedule throughout.

| Exercise | You see | You do |
| --- | --- | --- |
| Meaning in context | a sentence with the word marked | recall what it means there |
| Fill the gap | the same sentence with the word left out | type the word |

```mermaid
stateDiagram-v2
    [*] --> Meaning
    Meaning: Meaning in context
    state "Fill the gap" as Gap {
        Scrambled: Scrambled letters
        Spaces: A space for each letter
        Blank: One blank
        [*] --> Scrambled
        Scrambled --> Spaces
        Spaces --> Blank
    }
    Meaning --> Gap: two weeks and three reviews
    Gap --> Meaning: Don't know
```

A sense moves to fill the gap when both are true: Radica expects you to remember it for at least two weeks, and you have reviewed it at least three times. If you answer "Don't know" to a gap, it goes back to meaning in context.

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

Radica calculates a level for each sense from the review results. The word's level, `radica_strength`, is the lowest level among its highlighted senses. If the file and `reviews.jsonl` disagree, `reviews.jsonl` is correct and Radica updates the file.

## Open questions

These can wait until review is built.

- The names of the levels, and where one ends and the next begins. Proposed: new, learning, familiar, solid.
- When a sense moves from one fill-the-gap step to the next.
- Whether Radica checks what you type or you grade yourself, and how accents and phrases are treated.
- Whether to add other exercises, such as giving the word from its definition, or practising verb and noun forms.

These are still to be settled before word files can be planned:

- Whether the dictionary says which auxiliary goes with which sense.
- What happens to the sentence in "Da controllare" when you discard it.

These are left for later:

- Showing where each fact came from (Issue #60 Spec: show the source of each word-data field on the card), a near-term improvement.
- Synonyms and more examples (Issue #76 Spec: synonyms and more examples).
- Telling apart highlights under two headings with the same text (Issue #94 Tell apart highlights under repeated headings).
- Links between related word files, such as `lavare.md` and `lavarsi.md` (Issue #95 Link related word files).

## Where we stopped

As of 2026-12-25. Next, in this order:

1. Settle the two questions about word files above.
2. Decide the rules marked **(proposed)**.
3. Settle the order of work within the My words milestone, which now includes the former Making sense issues. Word files need a proposed sense for each sentence, so Issue #62 Spec: sense-selection and Issue #89 Spec: queue for new senses come before or with them.

Related issues: Issue #35 Spec: word-note-generation, Issue #57 Spec: block ids for highlights in lists, quotes and tables, Issue #89 Spec: queue for new senses, Issue #90 Page that explains the Italian abbreviations.
