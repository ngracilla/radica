## Context

`scripts/build-dictionary.py` builds `dictionary.sqlite` from the Italian Wiktionary extract and Morph-it!. A Wiktionary "form of" entry is saved as (form, lemma) without its part of speech and linked to every lemma with that spelling. Morph-it! forms are matched by part of speech, but fall back to every entry with that spelling when none matches. Entries with no definition are skipped. The unit tests use small hand-made dictionaries, so nothing checks what the script produces.

A trial build with the changes below, against the distinct words of the Universal Dependencies ISDT and PUD test sets (6,460):

| Kind | Listed: now → trial | First without a sentence: now → trial |
| --- | --- | --- |
| All | 89.5 → 91.5 | 73.2 → 76.3 |
| Verbs | 93.2 → 96.0 | 80.5 → 88.9 |
| Nouns | 91.8 → 92.9 | 70.4 → 70.6 |
| Adjectives | 82.9 → 85.8 | 71.4 → 73.3 |
| Adverbs | 68.5 → 71.0 | 56.0 → 56.9 |

## Goals / Non-Goals

**Goals:** correct links between forms and entries; include the words that lack only a definition; tests that would have caught this.

**Non-Goals:** new word sources, expressions (#103), definitions for undefined words (#75), choosing between a real noun and a real verb without a sentence.

## Decisions

- **Form-of links carry the part of speech** and link only to entries that match. No fallback when none matches.
- **Morph-it! loses its fallback too.** The trial showed no loss.
- **Undefined entries** are kept for noun, verb, adjective and adverb when the entry is not a "form of" entry and no defined entry has the same spelling and part of speech. They are numbered after all defined entries, so the existing order by rank prefers a defined one with no change to the schema or the lookup.
- **No app change for the card and panel**: they already handle a word without a definition. Only the line on a source's screen needs it.
- **Reflexive verbs**: an undefined reflexive entry would replace the plain verb's definition (244 verbs), so the app keeps the plain entry in that case.
- **Two levels of test.** `scripts/test_build_dictionary.py` (Python `unittest`, standard library) builds from a few invented source entries. `scripts/check-dictionary.py` checks the real built file: named words, then coverage. A Swift unit test cannot do the second, because the file is not in Git.
- **Lowest accepted figures** are the trial column above, written in the check script, except two, set from the first real build: adjectives first 72.9 (the trial had 73.3 with undefined entries left in source order) and adverbs listed 70.7 (the trial used newer test data than r2.15).
- **Test data** is the two test sets at Universal Dependencies release r2.15, downloaded into `scripts/.cache`. ISDT is licensed for non-commercial use, so neither file is committed; only percentages are published.
- **iPhone check.** A unit test prints what `NLTagger` returns for a few invented sentences. The developer runs it on the iPhone. If it returns no readings for Italian, the app asks for the language data (`NLTagger.requestAssets`) and the developer runs it again. The fix for *diede* does not depend on the result.

## Risks / Trade-offs

- [A few noun uses of adjectives and pronouns, such as *tutti* or *altri*, no longer lead to a noun entry: 9 of 6,460 in the trial] → accepted; they still lead to any entry that lists the form itself.
- [The corpora name some lemmas differently from Wiktionary, such as an adverb by its adjective, so no dictionary can score 100] → the figures are for comparing builds.
- [Undefined words show less on the card] → they say so; before, they were not found.
