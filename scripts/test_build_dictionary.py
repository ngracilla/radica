"""Tests for build-dictionary.py, built from a few invented source entries.

Run from the repository root:

    python3 -m unittest discover -s scripts
"""

import contextlib
import importlib.util
import io
import json
import sqlite3
import tarfile
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent / "build-dictionary.py"
spec = importlib.util.spec_from_file_location("build_dictionary", SCRIPT)
builder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(builder)


def entry(word, pos, gloss=None, forms=()):
    """An entry with a definition, or without one when no gloss is given."""
    gloss = gloss or "definizione mancante; se vuoi, aggiungila tu"
    return {"lang_code": "it", "word": word, "pos": pos, "senses": [{"glosses": [gloss]}],
            "forms": [{"form": form, "tags": []} for form in forms]}


def form_of(word, pos, target=None):
    """An entry that only says "form of" another word."""
    sense = {"glosses": [f"forma di {target}"], "tags": ["form-of"]}
    if target:
        sense["form_of"] = [{"word": target}]
    return {"lang_code": "it", "word": word, "pos": pos, "senses": [sense]}


# *tare* is a noun and a verb, and *tare* the noun comes first, as *dare* does in Wiktionary.
ENTRIES = [
    entry("tare", "noun", "quello che si deve"),
    entry("tare", "verb", "consegnare"),
    entry("gatto", "noun", "animale"),
    form_of("tiede", "verb", "tare"),
    form_of("tari", "noun", "tare"),
    form_of("tubito", "adv", "tare"),
    entry("stimpare", "verb", forms=["stimpo"]),
    entry("lenda", "noun"),
    entry("lenda", "noun", "cosa lenta", forms=["lende"]),
    entry("tare", "verb"),
    form_of("tirono", "verb"),
]

MORPHIT = [
    ("tava", "tare", "VER:ind+impf+1+s"),
    ("tarino", "tare", "NOUN-M:s"),
    ("tamente", "tare", "ADV"),
    ("gattaccio", "gatto", "ADJ:pos+m+s"),
]


class BuildTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(folder.cleanup)
        root = Path(folder.name)
        wiktionary = root / "it-extract.jsonl"
        wiktionary.write_text("".join(json.dumps(e) + "\n" for e in ENTRIES), encoding="utf-8")
        morphit = root / "morph-it.tgz"
        data = "".join("\t".join(row) + "\n" for row in MORPHIT).encode("latin-1")
        with tarfile.open(morphit, "w:gz") as archive:
            member = tarfile.TarInfo("morph-it/morph-it_048.txt")
            member.size = len(data)
            archive.addfile(member, io.BytesIO(data))
        out = root / "dictionary.sqlite"
        with contextlib.redirect_stdout(io.StringIO()):
            builder.build(wiktionary, morphit, out)
        cls.db = sqlite3.connect(out)
        cls.addClassCleanup(cls.db.close)

    def leads_to(self, form):
        """The entries a written form leads to, as the app looks them up: (word, part of speech)."""
        rows = self.db.execute(
            "SELECT word, pos FROM lemma WHERE id IN "
            "(SELECT lemma_id FROM form_index WHERE form = ?1 UNION SELECT id FROM lemma WHERE key = ?1) "
            "ORDER BY rank", (form,))
        return list(rows)

    def definitions(self, word, pos):
        rows = self.db.execute(
            "SELECT (SELECT COUNT(*) FROM sense WHERE lemma_id = lemma.id) FROM lemma "
            "WHERE key = ? AND pos = ? ORDER BY rank", (word, pos))
        return [count for (count,) in rows]

    # Part of speech

    def test_verb_form_leads_only_to_the_verb(self):
        self.assertEqual(self.leads_to("tiede"), [("tare", "verb")])

    def test_noun_form_leads_only_to_the_noun(self):
        self.assertEqual(self.leads_to("tari"), [("tare", "noun")])

    def test_form_with_no_entry_of_its_kind_leads_nowhere(self):
        self.assertEqual(self.leads_to("tubito"), [])

    def test_morphit_forms_match_the_part_of_speech(self):
        self.assertEqual(self.leads_to("tava"), [("tare", "verb")])
        self.assertEqual(self.leads_to("tarino"), [("tare", "noun")])
        self.assertEqual(self.leads_to("tamente"), [])
        self.assertEqual(self.leads_to("gattaccio"), [])

    # Words without a definition

    def test_verb_without_a_definition_is_kept_with_its_forms(self):
        self.assertEqual(self.definitions("stimpare", "verb"), [0])
        self.assertEqual(self.leads_to("stimpo"), [("stimpare", "verb")])

    def test_defined_entry_replaces_an_undefined_one(self):
        self.assertEqual(self.definitions("lenda", "noun"), [1])
        self.assertEqual(self.definitions("tare", "verb"), [1])

    def test_undefined_entries_come_after_defined_ones(self):
        undefined, = self.db.execute("SELECT rank FROM lemma WHERE key = 'stimpare'").fetchone()
        defined, = self.db.execute("SELECT MAX(rank) FROM lemma WHERE id IN (SELECT lemma_id FROM sense)").fetchone()
        self.assertGreater(undefined, defined)

    def test_form_of_entry_is_not_added_as_a_word(self):
        self.assertEqual(self.definitions("tiede", "verb"), [])
        self.assertEqual(self.definitions("tirono", "verb"), [])


if __name__ == "__main__":
    unittest.main()
