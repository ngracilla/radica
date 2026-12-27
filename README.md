# Radica

Radica is an iPhone app for learning Italian words from real reading.

<img src="docs/word-detail.png" alt="The word panel for the Italian noun radice, with its definition and an example sentence" width="280">

## The problem

A new word met while reading in another language is easy to look up and just as easy to forget. Ready-made vocabulary lists do not help much: their words come without the sentence that made them worth learning.

## What Radica does

Radica reads pages saved to [Obsidian](https://obsidian.md), a note-taking app, finds the words highlighted in them, and lists the ones that need a meaning. Once the reader has chosen a word's meaning, the word has a card. The cards are swiped through. Tapping a card, or a word in a list, opens a panel with:

- the dictionary form, such as *mangiare* for *ho mangiato*
- the definition, in Italian, when the dictionary has one
- grammar, such as a noun's gender or a verb's auxiliary
- the word's forms and origin, when the dictionary has them
- the sentence the word was highlighted in, with a way back to its source, the saved page

Under each sentence, the button "Scegli il significato" (choose the meaning) lists the definitions. The reader taps the one that fits, or writes a new one. Radica saves the choice in the vault, in one file for each word. A word that was looked up wrongly can be corrected at the same time. For a word the dictionary does not have, such as *corpicino*, the reader can enter the word it comes from, *corpo*, and use one of its definitions.

Lookups work offline. Pages, highlights and word files stay in the Obsidian vault, as plain text files.

The folder button opens the vault screen. It lists the words that need a meaning, the sources, and the words with a chosen meaning.

## From a highlight to a card

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 360}}}%%
flowchart TD
    note["<b>Obsidian vault</b><br>a saved page in the sources folder,<br>with a ==highlighted== word"]

    subgraph app["Radica, on the iPhone"]
        find["<b>1.</b> Find the highlight and its sentence"]
        read["<b>2.</b> Ask for its part of speech and dictionary form"]
        look["<b>3.</b> Look up the dictionary entry"]
        gather["<b>4.</b> Gather definition, grammar, forms, origin"]
        list["<b>5.</b> List the word under Needs a meaning"]
        choose["<b>6.</b> The reader chooses the meaning<br>in the word's panel"]
        enter["The reader enters another word:<br>the root word, or a correction"]
        card["<b>7.</b> Word card"]
        find --> read --> look --> gather --> list --> choose
        choose -- "wrong word, or not<br>in the dictionary" --> enter
        enter -- "looked up again" --> look
    end

    words["<b>Obsidian vault</b><br>one file for each word<br>in the words folder"]
    choose -- "saves the meaning,<br>sentence and link" --> words
    words -- "read back<br>on each scan" --> card

    note <-- "reads highlights,<br>adds ids" --> find

    apple(["Apple's Natural Language framework"])
    apple -.-> find
    apple -.-> read

    subgraph build["Made beforehand, on a Mac"]
        wiktionary[("Italian Wiktionary")]
        morphit[("Morph-it!")]
        script["build-dictionary.py"]
        dictionary[("dictionary.sqlite,<br>shipped inside the app")]
        wiktionary -- "words, definitions,<br>forms, origin" --> script
        morphit -- "more written<br>forms" --> script
        script --> dictionary
    end

    dictionary -.-> look
    dictionary -.-> gather
```

- **Lookups happen on the iPhone,** using only the dictionary inside the app and Apple's on-device tools.
- **Apple's tools** split the text into sentences and suggest how each word is used, such as noun or verb. The app asks Apple for the Italian language data this needs; nothing from the vault is sent. Without a suggestion, the dictionary alone decides.
- **A highlight the dictionary does not have** is still listed, and its panel says so. The reader can write its meaning, or take it from the word it comes from, and then it has a card.
- **The word files are the only record of the choices.** Edits made to them in Obsidian show in the app, and a saved word keeps its card when its source is deleted. Deleting a word's file removes the saved word.

## Where it stands

Radica is at an early stage.

Working today:

- finding highlights in the saved pages
- a list of the words that need a meaning, and a panel for each highlighted word
- a card for each word with a chosen meaning
- choosing or writing the meaning that fits each sentence, and correcting the word
- using the meanings of the root word for a word the dictionary does not have
- a file for each word with a chosen meaning, saved in the vault

Current limits:

- The sentence helps to choose the entry, such as noun or verb, but Apple's tools can get it wrong.
- Radica does not suggest which definition fits a sentence. Until one is chosen, the sentence is under "Da decidere" in the word's panel, and the dictionary's first definition is shown.
- While word files are still downloading from iCloud, a meaning cannot be chosen.
- A saved word can be removed only by deleting its file in Obsidian.
- Radica does not find the root word of a missing word by itself.
- Many Italian expressions are not in the dictionary.
- Some words are in the dictionary without a definition.

Planned:

- fuller word files, with forms and origin
- suggesting the meaning that fits the sentence
- more expressions
- review over time, so that words are remembered

## Trying it

Radica is not in the App Store. Running it means building it with Xcode: see [Setup and development](docs/setup.md).

## Credits

The word cards use [Instrument Serif](https://github.com/Instrument/instrument-serif), under the [SIL Open Font License](Radica/Radica/Fonts/OFL.txt). Word data comes from [Italian Wiktionary](https://it.wiktionary.org) and [Morph-it!](https://docs.sslmit.unibo.it/doku.php?id=resources:morph-it); see [Dictionary data](docs/setup.md#dictionary-data).

## License

© 2026 Nick Gracilla. All rights reserved. The source is public to share how the app is built. Instrument Serif is under its own [SIL Open Font License](Radica/Radica/Fonts/OFL.txt).
