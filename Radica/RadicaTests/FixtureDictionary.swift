import Foundation
import SQLite3
@testable import Radica

/// A tiny dictionary of invented entries, made from the same schema file as the real one.
enum FixtureDictionary {
    struct Entry {
        var word: String
        var kind = "noun"
        var gender: String? = nil
        var auxiliary: String? = nil
        var etymology: String? = nil
        var senses: [String] = ["definizione"]
        var forms: [(label: String, value: String)] = []
        /// Other written forms that lead to this entry, with the source that lists them.
        var seenAs: [(form: String, source: String)] = []
    }

    static let schemaURL = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Radica/Dictionary/schema.sql")

    static func make(_ entries: [Entry]) throws -> WordDictionary {
        let url = FileManager.default.temporaryDirectory.appending(path: "fixture-\(UUID().uuidString).sqlite")
        var database: OpaquePointer?
        guard sqlite3_open(url.path, &database) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
        defer { sqlite3_close(database) }
        try run(database, try String(contentsOf: schemaURL, encoding: .utf8))
        for (index, entry) in entries.enumerated() {
            let id = index + 1
            try run(database, """
                INSERT INTO lemma (id, word, key, pos, gender, auxiliary, etymology, rank) VALUES \
                (\(id), \(q(entry.word)), \(q(entry.word.lowercased())), \(q(entry.kind)), \(q(entry.gender)), \
                \(q(entry.auxiliary)), \(q(entry.etymology)), \(id));
                """)
            for (position, gloss) in entry.senses.enumerated() {
                try run(database, "INSERT INTO sense VALUES (\(id), \(position), \(q(gloss)));")
            }
            for form in entry.forms {
                try run(database, "INSERT INTO form VALUES (\(id), \(q(form.label)), \(q(form.value)));")
                try run(database, "INSERT OR IGNORE INTO form_index VALUES (\(q(form.value)), \(id), 'wiktionary');")
            }
            for seen in entry.seenAs {
                try run(database, "INSERT OR IGNORE INTO form_index VALUES (\(q(seen.form)), \(id), \(q(seen.source)));")
            }
        }
        try run(database, "INSERT INTO meta VALUES ('built', '2026-01-01');")
        return try WordDictionary(url: url)
    }

    private static func q(_ text: String?) -> String {
        guard let text else { return "NULL" }
        return "'" + text.replacingOccurrences(of: "'", with: "''") + "'"
    }

    private static func run(_ database: OpaquePointer?, _ sql: String) throws {
        guard sqlite3_exec(database, sql, nil, nil, nil) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
    }
}
