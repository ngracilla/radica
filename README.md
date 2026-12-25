# Radica

Radica is an iPhone app for learning Italian words from what you actually read.

<img src="docs/word-detail.png" alt="The word panel for the Italian noun radice, with its definition and an example sentence" width="280">

## The problem

When you read in another language, you meet words you don't know. You look one up, carry on, and a week later it is gone. Ready-made vocabulary lists don't help much: the words are someone else's, without the sentence that made you care about them.

## What Radica does

You read pages you have saved to [Obsidian](https://obsidian.md), a note-taking app, and highlight the words you want to learn. Radica finds those highlights and makes a card for each word, which you swipe through. Tap a card to see:

- the dictionary form, so *ho mangiato* leads you to *mangiare*
- the definition, in Italian
- the grammar you need, such as a noun's gender or a verb's auxiliary
- the forms of the word and where it comes from, when the dictionary has them
- your own sentence, with a way back to the page it came from

Lookups work offline. Your reading and highlights stay in your own notes, as plain text files.

## Where it stands

Radica is early and still being built. Today your highlighted words appear as cards, with a panel for each word. The definition shown first is the dictionary's first, which is not always the meaning in your sentence.

Next:

- a note for each word, saved in your vault
- choosing the meaning that fits your sentence
- review over time, so that words stay with you

## Trying it

Radica is not in the App Store. To run it you build it yourself with Xcode: see [Setup and development](docs/setup.md).

## Credits

The word cards use [Instrument Serif](https://github.com/Instrument/instrument-serif), under the [SIL Open Font License](Radica/Radica/Fonts/OFL.txt). Word data comes from [Italian Wiktionary](https://it.wiktionary.org) and [Morph-it!](https://docs.sslmit.unibo.it/doku.php?id=resources:morph-it); see [Dictionary data](docs/setup.md#dictionary-data).

## License

© 2026 Nick Gracilla. All rights reserved. The source is public to share how the app is built. Instrument Serif is under its own [SIL Open Font License](Radica/Radica/Fonts/OFL.txt).
