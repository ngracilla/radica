## Context

`FormTables.nominalForms` builds one table for nouns and adjectives from labelled forms such as "femminile plurale". The dictionary does not list the headword among the forms, so the function puts it in the singular of its own gender. A plural without a gender has the label "plurale".

`Gender` is masculine or feminine, and a noun with both in the dictionary (`masculine,feminine`) becomes nil, the same as a noun without a gender. The view therefore cannot tell *cantante* from *bottiglia*.

Counted in the built dictionary, among noun entries with forms: 484 have no gender, 1,166 have both, 196 have a feminine singular without a feminine plural, and 18 have the marker *inv*.

## Goals / Non-Goals

**Goals:** the rules are plain functions that unit tests can check; the view only shows lines of text.

**Non-Goals:** correcting the dictionary's data, such as stray punctuation in a few forms; the *inv* marker in adjective tables; verb forms (Issue #64 Improve the presentation of verb forms).

## Decisions

### Lines of text, separate from the tables

A new function returns a noun's lines as strings, and the view shows each as a wrapping text. `nominalForms` stays for adjectives and loses its noun cases. Giving `FormTable` a mode without headings was rejected, because a line needs articles and joining, not columns.

### Keep both genders

`Word` holds the list of genders the dictionary gives. The single `gender` is worked out from it, and stays nil for both, so the abbreviation on the card remains "s.". A third `Gender` case was rejected: every place that uses a gender would have to handle it.

### Where the headword goes

The headword is the singular of each of the noun's genders where the dictionary lists none. If a singular is listed for all of them and none is the headword, the headword is itself a plural, such as *imprenditori*, and fills the missing plural.

When the noun has no gender but its forms have both, such as *somaro* with *somara*, *somari* and *somare*, the headword fills the singular that is missing. This uses the labels of the forms, not the ending of the word. Forms of one gender only do not say which gender the noun has, so the noun and its unlabelled plural go on a line without articles, before the line of those forms.

A plural without a gender belongs to the noun's own genders, and is used only where there is no plural with that gender.

### Articles

| | Singular | Plural |
| --- | --- | --- |
| Masculine | *il*; *lo* before the special spellings; *l'* before a vowel or *h* | *i*; *gli* before the special spellings, a vowel or *h* |
| Feminine | *la*; *l'* before a vowel or *h* | *le* |

The special spellings are *s* with a consonant, *z*, *x*, *y*, *gn*, *ps*, *pn*, and *i* with a vowel, as in *lo iato*. The last one also keeps *la* in the feminine: *la iena*. *Gli dei* is an exception. `takesLo` in `HighlightResolver.swift` already has this list for reading highlights, so the two share it, and *pt*, *ct*, *ft* and *mn* are added.

### Plurals in *-a*

About 30 masculine nouns in *-o* have a plural in *-a*, such as *uovo*, *dito* and *paio*. The dictionary labels it only "plurale", so the noun's gender would give *gli uova*. These plurals are feminine, so they get *le*. The rule needs the noun to be masculine, to end in *-o*, and the plural to end in *-a*.

### Two plurals

Several plurals are joined with " / ", as the auxiliaries are, because the comma already separates singular from plural. Each has its own article, and they are in alphabetical order, as in the table today. When the dictionary splits the plurals over two entries, as for *braccio*, each entry shows its own. For a noun with both genders and one plural in *-i* and one in *-e*, such as *consumista*, the first is the masculine and the second the feminine.

### Odd values

*inv* is compared without surrounding punctuation, because one entry has it in quotation marks. A form without any letter, such as "....", is ignored.

## Risks / Trade-offs

- [The *-a* rule is wrong for a compound such as *portauovo*, whose plural is *i portauova*] → accepted; it is right for the common words.
- [Some dictionary entries are wrong, such as verbs listed as nouns, and their lines will be wrong or long] → as in the table today; the line wraps.
- [The change to the shared spelling rule could affect how highlights are read] → the existing highlight tests must pass unchanged.
- [`root-word-meaning` is being built and also changes `Word` and `WordDetailView`] → start this build after that change has merged.
