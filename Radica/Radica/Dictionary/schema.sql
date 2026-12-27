-- The tables of the dictionary file. scripts/build-dictionary.py builds the file with this schema,
-- and the unit tests make a tiny dictionary from the same file.

CREATE TABLE meta (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);

-- One row per dictionary entry: a word or a phrase, in the order of the source. Entries without a definition
-- (nouns, verbs, adjectives and adverbs only) come after all the others.
CREATE TABLE lemma (
    id INTEGER PRIMARY KEY,
    word TEXT NOT NULL,
    -- The word in lowercase with single spaces, for lookups.
    key TEXT NOT NULL,
    -- noun, verb, adjective, adverb, phrase or other
    pos TEXT NOT NULL,
    -- masculine, feminine or both; null when not a noun or not known
    gender TEXT,
    -- avere, essere or avere,essere; null when not a verb or not known
    auxiliary TEXT,
    etymology TEXT,
    rank INTEGER NOT NULL
);
CREATE INDEX lemma_key ON lemma (key);

CREATE TABLE sense (
    lemma_id INTEGER NOT NULL,
    position INTEGER NOT NULL,
    gloss TEXT NOT NULL,
    PRIMARY KEY (lemma_id, position)
);

-- The forms a card shows. The label is a key such as gerund, participle-past, present-1s, m-pl or f-sg.
CREATE TABLE form (
    lemma_id INTEGER NOT NULL,
    label TEXT NOT NULL,
    value TEXT NOT NULL
);
CREATE INDEX form_lemma ON form (lemma_id);

-- Every written form that leads to a lemma, with the source that listed it: wiktionary or morphit.
CREATE TABLE form_index (
    form TEXT NOT NULL,
    lemma_id INTEGER NOT NULL,
    source TEXT NOT NULL,
    UNIQUE (form, lemma_id, source)
);
CREATE INDEX form_index_form ON form_index (form);
