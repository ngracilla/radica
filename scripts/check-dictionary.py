#!/usr/bin/env python3
"""Checks a built dictionary: named words, then coverage of annotated Italian text.

Coverage is measured on the test sets of two Universal Dependencies treebanks, downloaded to
scripts/.cache on the first run and never committed:

  - UD Italian ISDT, CC BY-NC-SA 3.0 (non-commercial)
  - UD Italian PUD, CC BY-SA 3.0

Run from the repository root:

    python3 scripts/check-dictionary.py
"""

import argparse
import importlib.util
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TREEBANK_URL = "https://raw.githubusercontent.com/UniversalDependencies/UD_Italian-{}/r2.15/{}"
TREEBANKS = {"ISDT": "it_isdt-ud-test.conllu", "PUD": "it_pud-ud-test.conllu"}
KINDS = {"VERB": "verb", "AUX": "verb", "NOUN": "noun", "ADJ": "adjective", "ADV": "adverb"}

# Written forms of verbs that must lead to no other kind of word.
VERB_ONLY = {"diede": "dare", "fece": "fare", "andò": "andare", "ebbe": "avere"}
# Written forms that must lead to their verb, whatever else they lead to.
VERB_AMONG = {"sapeva": "sapere", "poteva": "potere", "voleva": "volere"}
# Verbs that must be in the dictionary.
FOUND = ["stampare", "inseguire", "suscitare"]

# The lowest accepted percentages: (right entry listed, right entry first without a sentence).
LOWEST = {
    "all": (91.5, 76.3),
    "verb": (96.0, 88.9),
    "noun": (92.9, 70.6),
    "adjective": (85.8, 72.9),
    "adverb": (70.7, 56.9),
}


def load_builder():
    spec = importlib.util.spec_from_file_location("build_dictionary", ROOT / "scripts/build-dictionary.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def candidates(db, form):
    """The entries a written form leads to, in the order the app tries them: (word, part of speech)."""
    return db.execute(
        "SELECT key, pos FROM lemma WHERE id IN "
        "(SELECT lemma_id FROM form_index WHERE form = ?1 UNION SELECT id FROM lemma WHERE key = ?1) "
        "ORDER BY rank", (form,)).fetchall()


def check_words(db):
    failures = []
    for form, verb in VERB_ONLY.items():
        found = candidates(db, form)
        if (verb, "verb") not in found or any(pos != "verb" for _, pos in found):
            failures.append(f"{form}: should lead only to the verb {verb}, leads to {found}")
    for form, verb in VERB_AMONG.items():
        if (verb, "verb") not in candidates(db, form):
            failures.append(f"{form}: should lead to the verb {verb}, leads to {candidates(db, form)}")
    for verb in FOUND:
        if (verb, "verb") not in candidates(db, verb):
            failures.append(f"{verb}: the verb is not found")
    return failures


def read_words(paths):
    """The distinct (written form, lemma, kind) of the annotated text."""
    words = set()
    for path in paths:
        for line in path.read_text(encoding="utf-8").split("\n"):
            parts = line.split("\t")
            if len(parts) > 3 and parts[0].isdigit() and parts[3] in KINDS and parts[1].isalpha():
                words.add((parts[1].lower(), parts[2].lower(), KINDS[parts[3]]))
    return words


def coverage(db, words):
    """For each kind, the percentages of words whose right entry is listed, and listed first."""
    counts = {kind: [0, 0, 0] for kind in LOWEST}
    for form, lemma, kind in words:
        found = candidates(db, form)
        for name in ("all", kind):
            counts[name][0] += 1
            counts[name][1] += (lemma, kind) in found
            counts[name][2] += found[:1] == [(lemma, kind)]
    return {name: (total, round(100 * listed / max(total, 1), 1), round(100 * first / max(total, 1), 1))
            for name, (total, listed, first) in counts.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--dictionary", type=Path, default=ROOT / "Radica/Radica/Dictionary/dictionary.sqlite")
    parser.add_argument("--cache", type=Path, default=ROOT / "scripts/.cache")
    args = parser.parse_args()

    download = load_builder().download
    paths = [download(TREEBANK_URL.format(name, file), args.cache / file) for name, file in TREEBANKS.items()]
    db = sqlite3.connect(f"{args.dictionary.resolve().as_uri()}?mode=ro", uri=True)

    failures = check_words(db)
    print(f"{'kind':<10} {'words':>6} {'listed':>14} {'first':>14}")
    for name, (total, listed, first) in coverage(db, read_words(paths)).items():
        lowest_listed, lowest_first = LOWEST[name]
        print(f"{name:<10} {total:>6} {listed:>6} (≥{lowest_listed}) {first:>6} (≥{lowest_first})")
        if listed < lowest_listed:
            failures.append(f"{name}: listed {listed}, lowest accepted {lowest_listed}")
        if first < lowest_first:
            failures.append(f"{name}: first {first}, lowest accepted {lowest_first}")

    for failure in failures:
        print(f"FAIL {failure}")
    print(f"{len(failures)} failures" if failures else "all checks passed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
