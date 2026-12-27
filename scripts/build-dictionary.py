#!/usr/bin/env python3
"""Builds the dictionary file that Radica bundles, from public downloads.

Sources (credit and share-alike apply to the file this script writes):
  - Italian Wiktionary, via kaikki.org (CC BY-SA), for entries, senses, forms and etymology
  - Morph-it! (CC BY-SA 2.0 or LGPL), for more written forms of words

Usage, from the repository root:
  python3 scripts/build-dictionary.py
  python3 scripts/build-dictionary.py --wiktionary it-extract.jsonl.gz --morphit morph-it.tgz

Downloads are kept in scripts/.cache (ignored by Git). The output is
Radica/Radica/Dictionary/dictionary.sqlite (ignored by Git). Only Python's standard library is used.
"""
import argparse
import datetime
import gzip
import io
import json
import re
import sqlite3
import sys
import tarfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WIKTIONARY_URL = "https://kaikki.org/dictionary/downloads/it/it-extract.jsonl.gz"
MORPHIT_URL = "https://docs.sslmit.unibo.it/lib/exe/fetch.php?media=resources:morph-it.tgz"

# Parts of speech of Wiktionary entries kept in the dictionary.
POS = {
    "noun": "noun", "verb": "verb", "adj": "adjective", "adv": "adverb",
    "phrase": "phrase", "adv_phrase": "phrase", "prep_phrase": "phrase", "verb_phrase": "phrase",
    "name": "other", "pron": "other", "prep": "other", "conj": "other", "art": "other",
    "intj": "other", "num": "other",
}
MORPHIT_POS = {"VER": "verb", "NOUN": "noun", "ADJ": "adjective", "ADV": "adverb"}
# Entries of these kinds are kept even without a definition: they are still words to find.
KEPT_UNDEFINED = {"noun", "verb", "adjective", "adverb"}
PERSON = {"first-person": "1", "second-person": "2", "third-person": "3"}


def download(url, destination):
    if destination.exists():
        print(f"using {destination}")
        return destination
    destination.parent.mkdir(parents=True, exist_ok=True)
    print(f"downloading {url}")
    request = urllib.request.Request(url, headers={"User-Agent": "radica-dictionary-build"})
    with urllib.request.urlopen(request, timeout=120) as response:
        data = response.read()
    destination.write_bytes(data)
    return destination


def normalize(word):
    return re.sub(r"\s+", " ", word.strip().lower())


def form_label(pos, tags):
    """The key under which a form is shown on a card, or None for forms the card does not show."""
    tags = set(tags or [])
    if pos == "verb":
        if tags & {"subjunctive", "conditional", "imperative", "future", "past-historic"}:
            return None
        if "gerund" in tags:
            return "gerund"
        if "participle" in tags:
            return "participle-present" if "present" in tags else "participle-past" if "past" in tags else None
        tense = "present" if "present" in tags else "imperfect" if "imperfect" in tags else None
        person = next((PERSON[t] for t in tags if t in PERSON), None)
        number = "s" if "singular" in tags else "p" if "plural" in tags else None
        return f"{tense}-{person}{number}" if tense and person and number else None
    if pos in ("noun", "adjective"):
        gender = "m" if "masculine" in tags else "f" if "feminine" in tags else None
        number = "sg" if "singular" in tags else "pl" if "plural" in tags else None
        if gender and number:
            return f"{gender}-{number}"
        return "pl" if number == "pl" else None
    return None


def auxiliary_of(forms):
    text = " ".join(f["form"] for f in forms if "auxiliary" in f.get("tags", []))
    found = [a for a in ("avere", "essere") if a in text]
    return ",".join(found) or None


def gender_of(tags):
    tags = set(tags or [])
    found = [g for g in ("masculine", "feminine") if g in tags]
    return ",".join(found) or None


def read_wiktionary(path):
    """Returns the lemma rows and the form-of links read from the Wiktionary extract."""
    lemmas = []
    links = []  # (surface form, lemma word, part of speech)
    opener = gzip.open if str(path).endswith(".gz") else open
    with opener(path, "rt", encoding="utf-8") as stream:
        for line in stream:
            entry = json.loads(line)
            if entry.get("lang_code") != "it":
                continue
            word = entry["word"]
            kind = POS.get(entry.get("pos"))
            if kind is None:
                continue
            senses, form_of = [], []
            is_form_of = False
            for sense in entry.get("senses", []):
                glosses = [g for g in sense.get("glosses", []) if not g.startswith("definizione mancante")]
                if sense.get("form_of") or "form-of" in (sense.get("tags") or []):
                    is_form_of = True
                    form_of += [item["word"] for item in sense.get("form_of", [])]
                elif glosses:
                    senses.append(glosses[0][:400])
            if not senses:
                links += [(word, target, kind) for target in form_of]
                if is_form_of or kind not in KEPT_UNDEFINED:
                    continue
            forms = entry.get("forms") or []
            kept = []
            for form in forms:
                text = form["form"]
                if "auxiliary" in form.get("tags", []) or " (" in text:
                    continue
                label = form_label(kind, form.get("tags"))
                kept.append((label, text))
            etymology = entry.get("etymology_texts") or ([entry["etymology_text"]] if entry.get("etymology_text") else [])
            etymology = next((e.strip() for e in etymology if e.strip()), None)
            lemmas.append({
                "word": word, "key": normalize(word), "pos": kind,
                "gender": gender_of(entry.get("tags")) if kind == "noun" else None,
                "auxiliary": auxiliary_of(forms) if kind == "verb" else None,
                "etymology": etymology[:1000] if etymology else None,
                "senses": senses[:10], "forms": kept,
            })
    return defined_first(lemmas), links


def defined_first(lemmas):
    """Puts the entries without a definition after all the others, so that they rank last. An undefined
    entry is left out when another of the same spelling and part of speech is already there."""
    defined = [lemma for lemma in lemmas if lemma["senses"]]
    seen = {(lemma["key"], lemma["pos"]) for lemma in defined}
    undefined = []
    for lemma in lemmas:
        if not lemma["senses"] and (lemma["key"], lemma["pos"]) not in seen:
            seen.add((lemma["key"], lemma["pos"]))
            undefined.append(lemma)
    return defined + undefined


def read_morphit(path):
    data = Path(path).read_bytes()
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:*") as archive:
        member = next(m for m in archive.getmembers() if re.search(r"morph-it_\d+\.txt$", m.name))
        text = archive.extractfile(member).read().decode("latin-1")
    rows = []
    for line in text.split("\n"):
        parts = line.split("\t")
        if len(parts) < 3 or " " in parts[0]:
            continue
        pos = MORPHIT_POS.get(re.split(r"[-:]", parts[2])[0])
        if pos:
            rows.append((parts[0].lower(), parts[1].lower(), pos))
    return rows


def build(wiktionary, morphit, out):
    print("reading Wiktionary")
    lemmas, links = read_wiktionary(wiktionary)
    print("reading Morph-it!")
    morph = read_morphit(morphit)

    temporary = out.with_suffix(".building")
    temporary.unlink(missing_ok=True)
    out.parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(temporary)
    db.executescript((ROOT / "Radica/Radica/Dictionary/schema.sql").read_text(encoding="utf-8"))

    by_key = {}
    for rank, lemma in enumerate(lemmas, start=1):
        cursor = db.execute(
            "INSERT INTO lemma (word, key, pos, gender, auxiliary, etymology, rank) VALUES (?,?,?,?,?,?,?)",
            (lemma["word"], lemma["key"], lemma["pos"], lemma["gender"], lemma["auxiliary"], lemma["etymology"], rank))
        identifier = cursor.lastrowid
        lemma["id"] = identifier
        by_key.setdefault(lemma["key"], []).append(lemma)
        db.executemany("INSERT INTO sense VALUES (?,?,?)", [(identifier, i, g) for i, g in enumerate(lemma["senses"])])
        shown = [(identifier, label, text) for label, text in lemma["forms"] if label]
        db.executemany("INSERT INTO form VALUES (?,?,?)", shown)
        db.executemany("INSERT OR IGNORE INTO form_index VALUES (?,?,?)",
                       [(normalize(text), identifier, "wiktionary") for _, text in lemma["forms"] if " " not in text])

    # Entries that only say "form of X" lead to X.
    form_of = 0
    for form, target, kind in links:
        for lemma in by_key.get(normalize(target), []):
            if lemma["pos"] != kind:
                continue
            db.execute("INSERT OR IGNORE INTO form_index VALUES (?,?,?)", (normalize(form), lemma["id"], "wiktionary"))
            form_of += 1

    # Morph-it! gives more forms, only for lemmas that have an entry here.
    added = 0
    for form, lemma_key, pos in morph:
        for lemma in by_key.get(lemma_key, []):
            if lemma["pos"] != pos:
                continue
            db.execute("INSERT OR IGNORE INTO form_index VALUES (?,?,?)", (form, lemma["id"], "morphit"))
            added += 1

    counts = {name: db.execute(f"SELECT COUNT(*) FROM {name}").fetchone()[0]
              for name in ("lemma", "sense", "form", "form_index")}
    counts["phrases"] = db.execute("SELECT COUNT(*) FROM lemma WHERE pos = 'phrase'").fetchone()[0]
    meta = {
        "built": datetime.date.today().isoformat(),
        "wiktionary": "Italian Wiktionary via kaikki.org, CC BY-SA",
        "wiktionary_file": Path(wiktionary).name,
        "morphit": "Morph-it!, CC BY-SA 2.0 or LGPL",
        "morphit_file": Path(morphit).name,
        **{f"count_{k}": str(v) for k, v in counts.items()},
    }
    db.executemany("INSERT INTO meta VALUES (?,?)", meta.items())
    db.commit()
    db.execute("VACUUM")
    db.close()
    out.unlink(missing_ok=True)
    temporary.rename(out)
    print(f"wrote {out} ({out.stat().st_size // 1_000_000} MB)")
    for name, value in counts.items():
        print(f"  {name}: {value}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--cache", type=Path, default=ROOT / "scripts/.cache")
    parser.add_argument("--out", type=Path, default=ROOT / "Radica/Radica/Dictionary/dictionary.sqlite")
    parser.add_argument("--wiktionary", type=Path, help="a downloaded it-extract.jsonl(.gz), instead of downloading")
    parser.add_argument("--morphit", type=Path, help="a downloaded morph-it.tgz, instead of downloading")
    args = parser.parse_args()
    wiktionary = args.wiktionary or download(WIKTIONARY_URL, args.cache / "it-extract.jsonl.gz")
    morphit = args.morphit or download(MORPHIT_URL, args.cache / "morph-it.tgz")
    build(wiktionary, morphit, args.out)


if __name__ == "__main__":
    sys.exit(main())
