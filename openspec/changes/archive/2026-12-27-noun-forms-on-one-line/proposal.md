## Why

"Forme" shows a noun's singular and plural in a table that is shifted to the right, because its first column, for the gender, is empty for most nouns. The forms have no article, so they do not show the gender, and a table is more than two words need. (Issue #117 Spec: show a noun's forms on one line, with their articles)

## What Changes

- A noun's singular and plural are on one line, each with its definite article and with a comma between them: *la radice, le radici*. The table and its headings go away for nouns.
- A noun with masculine and feminine forms, or with both genders in the dictionary, has one line for each gender.
- Without a gender in the dictionary, the forms have no articles. With only one of the two forms, that form is alone on its line.
- The marker *inv* is never shown for a noun: the word is repeated as its own plural.

Adjectives keep their table, and verbs do not change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `word-detail`: noun forms are lines with articles; the table is for adjectives only.

## Impact

- `FormTables`, `Word`, `WordDetailView`, and the spelling rule for *lo* and *gli* in `HighlightResolver.swift`.
- No change to the dictionary, the word files or the saved data, and no new dependency.
