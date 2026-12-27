import Foundation
import SQLite3
import Testing
@testable import Radica

struct WordDictionaryTests {
    private func sample() throws -> WordDictionary {
        try FixtureDictionary.make([
            .init(word: "gatto", kind: "noun", gender: "masculine", etymology: "dal latino tardo cattus",
                  senses: ["piccolo felino domestico", "persona furba"],
                  forms: [("m-pl", "gatti"), ("f-sg", "gatta")], seenAs: [("gatti", "morphit")]),
            .init(word: "mangiare", kind: "verb", auxiliary: "avere",
                  forms: [("participle-past", "mangiato"), ("gerund", "mangiando")]),
            .init(word: "tirare le somme", kind: "phrase", senses: ["trarre le conclusioni"]),
        ])
    }

    @Test func findsTheLemmaOfAWrittenForm() throws {
        let found = try sample().entries(form: "Gatti")
        #expect(found.map(\.entry.word) == ["gatto"])
        #expect(found.first?.sources == [.wiktionary, .morphit])
    }

    @Test func aLemmaLeadsToItself() throws {
        #expect(try sample().entries(form: "mangiare").map(\.entry.word) == ["mangiare"])
    }

    @Test func anUnknownFormLeadsNowhere() throws {
        #expect(try sample().entries(form: "xyzzy").isEmpty)
    }

    @Test func anEntryHasItsFields() throws {
        let dictionary = try sample()
        let cat = try #require(dictionary.entries(word: "gatto").first)
        #expect(cat.kind == .noun)
        #expect(cat.gender == "masculine")
        #expect(cat.etymology == "dal latino tardo cattus")
        #expect(dictionary.senses(of: cat) == ["piccolo felino domestico", "persona furba"])
        #expect(dictionary.forms(of: cat) == [DictionaryForm(label: "m-pl", value: "gatti"), DictionaryForm(label: "f-sg", value: "gatta")])
        let verb = try #require(dictionary.entries(word: "mangiare").first)
        #expect(verb.auxiliary == "avere")
    }

    @Test func aPhraseIsAnEntryFoundIgnoringCaseAndSpaces() throws {
        let found = try sample().entries(word: "  Tirare  le   SOMME ")
        #expect(found.map(\.word) == ["tirare le somme"])
        #expect(found.first?.kind == .phrase)
    }

    @Test func theFileRecordsWhenItWasBuilt() throws {
        #expect(try sample().meta()["built"] == "2026-01-01")
    }

    @Test func aMissingFileCannotBeOpened() {
        #expect(throws: (any Error).self) {
            _ = try WordDictionary(url: URL(filePath: "/nonexistent/dictionary.sqlite"))
        }
    }

    /// A failed open once closed its connection twice, which crashed whichever test was using SQLite at that moment.
    @Test func failedOpensDoNotDisturbOtherDatabases() {
        DispatchQueue.concurrentPerform(iterations: 2_000) { index in
            if index.isMultiple(of: 2) {
                _ = try? WordDictionary(url: URL(filePath: "/nonexistent/dictionary.sqlite"))
            } else {
                var database: OpaquePointer?
                #expect(sqlite3_open(":memory:", &database) == SQLITE_OK)
                #expect(sqlite3_exec(database, "CREATE TABLE t (a); INSERT INTO t VALUES (1);", nil, nil, nil) == SQLITE_OK)
                #expect(sqlite3_close(database) == SQLITE_OK)
            }
        }
    }
}
