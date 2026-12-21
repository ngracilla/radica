## Context

Vault access lists, reads and saves notes and keeps the vault open; it does not know any folder by name. The `source-capture` spec fixes the folder (`sources`) and the marker (`==word==`). The word card's example is a sentence plus the text to emphasize, which is what a highlight gives. Radica is expected to handle hundreds of notes; 1,000 small notes listed in no noticeable time in the vault spike.

This change only reads. Writing to a note (block ids, `radica_id`, `radica_processed`) is #32.

## Goals / Non-Goals

**Goals:**
- A parser that is a plain function from a note's text to its highlights, tested without files or a device.
- A first screen that shows real highlights from real notes.

**Non-Goals:**
- A stable identity for a highlight across edits: that needs block ids and `radica_id` (#32). Here a highlight is identified only by its note and position, and is rebuilt on each scan.
- Lemmas, definitions or cards (#34, #35).
- Remembering which highlights were looked at, or any state of Radica's own.

## Decisions

- **A small hand-written parser, not a Markdown library.** No library knows Obsidian's `==`, and a dependency would add more than it saves. The parser walks the text line by line: it skips frontmatter (the first `---` block), fenced code and math blocks, then looks for `==...==` outside inline code and inline math.
- **Blocks, not only paragraphs.** Clipped pages are full of lists, quotes and headings with no blank line between items, so a block ends at a blank line or where a list item, quote, heading or table row begins. Each block has a kind (paragraph, list item, quote, heading, table row), kept for #32, which will add block ids only to plain paragraphs.
- **Sentences from Apple's language tokenizer set to Italian.** It is built in and needs no dependency. The block is cleaned first, keeping the highlight markers, then split into sentences, and the sentence holding the highlight is used (two sentences if a highlight spans them). Abbreviations such as *sig.* and *ecc.* can fool it.
- **Readable text is cleaned by a few rules:** links become their text, wiki links become their alias or name, images and footnote marks are removed, bold, italic and highlight marks are removed. A highlight inside a link or bold text keeps only its words.
- **A highlight's text is trimmed of surrounding whitespace and nothing else.** Whether to trim punctuation at its edges is decided when words are generated (#35).
- **Scan the whole `sources` folder on each scan, on a background task**, and read notes with the existing file coordination. A note not yet on the device is not read: its download is requested and it is listed as downloading. No cache for now; add one if scanning becomes slow.
- **Results are plain values** (highlight, source), with the note's path, so #32 can attach identity to them later.
- **Opening Obsidian** uses its `obsidian://open` address with the vault's folder name and the note's path. It opens the note, not a paragraph; opening a paragraph is #32. Alternative: only copy the path, rejected as clumsy.
- **Where it shows:** a Sources section in the existing vault sheet, with a screen per source. Cards will become the main surface later; this is only the first view of real data.

## Risks / Trade-offs

- [Italian sentence splitting is wrong on abbreviations] → Accepted; the paragraph is kept too, and the sentence can be improved later without changing the spec.
- [Clipped Markdown has more variety than the cleaning rules cover] → Check on real clipped pages on the iPhone; add rules for what turns up.
- [A highlight spans two blocks or crosses formatting oddly] → Obsidian ends a highlight at a block boundary, so a highlight is always inside one block; odd formatting is covered by tests as it turns up.
- [`obsidian://` needs the vault's name, and Obsidian may name it differently from the folder] → Check on the device; if wrong, let the user set the name.
