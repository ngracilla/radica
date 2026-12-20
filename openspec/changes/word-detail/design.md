## Context

`WordCardView` shows the lemma and pronunciation at the top and the definition at the bottom, inside a vertical scroll view; `ContentView` pages the cards horizontally. `Word` has no examples, forms, synonyms or origin. The layout was chosen in a design exploration: tabs inside a slide-up panel.

## Goals / Non-Goals

**Goals:**
- A panel that a later "did you remember?" bar can be added to the bottom of.

**Non-Goals:**
- Recording whether a word was remembered, or any stored state.

## Decisions

- **A system sheet** (`.sheet`, large detent, visible drag indicator, background `#1F3129`). It gives swipe-down closing and accessibility behavior for free. Alternative: a custom overlay, which would match the mockup's peeking word more closely but means rebuilding those.
- **Opening:** the card acts as a button (also for VoiceOver), plus an upward drag recognized only when the card does not need to scroll and the drag is mostly vertical, so it does not compete with scrolling or paging.
- **Custom underlined tabs**, matching the mockup. Alternative: a segmented picker, which looks like a different app and truncates the longest title at large sizes. Tab titles must wrap or scroll at large sizes.
- **Data:** `examples` (sentence plus the substring to italicize), `forms` (label and value pairs), `synonyms`, optional `origin`. Forms: singular and plural for nouns, gender and number for adjectives, presente, imperfetto, futuro, participio and ausiliare for verbs, none for adverbs.
- **Debug launch arguments** `-openDetail YES` and `-tab <name>` alongside `-startWord`, because `simctl` cannot tap.

## Risks / Trade-offs

- [The upward drag may fight the card's scroll view or the pager] → Try it first; if it is unreliable, keep tap only and revise the spec.
- [Hand-written Italian content may be wrong] → The developer reviews it; it is placeholder data.
- [#22 also asks for the source sentence linked to its paragraph] → Not possible without a source; it stays open on the issue.
