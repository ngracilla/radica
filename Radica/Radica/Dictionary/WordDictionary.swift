import Foundation
import SQLite3

/// The kind of word an entry is. A phrase is an expression of several words.
nonisolated enum EntryKind: String, Sendable {
    case noun, verb, adjective, adverb, phrase, other
}

/// Which source listed a written form for a lemma.
nonisolated enum FormSource: String, Hashable, Sendable {
    case wiktionary, morphit
}

/// One entry of the dictionary: a word or a phrase with a definition.
nonisolated struct DictionaryEntry: Hashable, Sendable, Identifiable {
    let id: Int64
    let word: String
    let kind: EntryKind
    /// `masculine`, `feminine` or `masculine,feminine`; nil when not a noun or not known.
    let gender: String?
    /// `avere`, `essere` or `avere,essere` for a verb; nil when not known.
    let auxiliary: String?
    let etymology: String?
    /// The order of the entry in the source; lower comes first.
    let rank: Int
}

/// A labelled form of a lemma. The label is a key such as `gerund` or `m-pl`.
nonisolated struct DictionaryForm: Hashable, Sendable {
    let label: String
    let value: String
}

/// The dictionary file bundled in the app. It is read-only and works without the network.
nonisolated final class WordDictionary: @unchecked Sendable {
    private var database: OpaquePointer?

    /// The dictionary file inside the app, or nil when the app was built without it.
    static let bundled: WordDictionary? = {
        guard let url = Bundle.main.url(forResource: "dictionary", withExtension: "sqlite") else { return nil }
        return try? WordDictionary(url: url)
    }()

    init(url: URL) throws {
        // Serialized mode, so one connection can be used from background tasks.
        // When opening fails, `deinit` still runs and closes the connection. Closing it here too would free it twice.
        guard sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }

    deinit { sqlite3_close(database) }

    /// What the file records about itself: when it was built and from which sources.
    func meta() -> [String: String] {
        var result: [String: String] = [:]
        query("SELECT key, value FROM meta", []) { statement in
            result[Self.text(statement, 0) ?? ""] = Self.text(statement, 1) ?? ""
        }
        return result
    }

    /// Entries whose word is exactly `text`, ignoring case and extra spaces.
    func entries(word text: String) -> [DictionaryEntry] {
        entries("SELECT \(Self.entryColumns) FROM lemma WHERE key = ? ORDER BY rank", [Self.normalized(text)])
    }

    /// The entries that a written form leads to, with the sources that listed each, in dictionary order.
    func entries(form text: String) -> [(entry: DictionaryEntry, sources: Set<FormSource>)] {
        let key = Self.normalized(text)
        var result: [(DictionaryEntry, Set<FormSource>)] = []
        for entry in entries("""
            SELECT \(Self.entryColumns) FROM lemma WHERE id IN
              (SELECT lemma_id FROM form_index WHERE form = ?1 UNION SELECT id FROM lemma WHERE key = ?1)
            ORDER BY rank
            """, [key]) {
            var sources: Set<FormSource> = []
            query("SELECT source FROM form_index WHERE form = ? AND lemma_id = ?", [key, String(entry.id)]) { statement in
                if let raw = Self.text(statement, 0), let source = FormSource(rawValue: raw) { sources.insert(source) }
            }
            result.append((entry, sources))
        }
        return result
    }

    /// The glosses of an entry, the first sense first.
    func senses(of entry: DictionaryEntry) -> [String] {
        var result: [String] = []
        query("SELECT gloss FROM sense WHERE lemma_id = ? ORDER BY position", [String(entry.id)]) { statement in
            if let gloss = Self.text(statement, 0) { result.append(gloss) }
        }
        return result
    }

    func forms(of entry: DictionaryEntry) -> [DictionaryForm] {
        var result: [DictionaryForm] = []
        query("SELECT label, value FROM form WHERE lemma_id = ? ORDER BY rowid", [String(entry.id)]) { statement in
            if let label = Self.text(statement, 0), let value = Self.text(statement, 1) {
                result.append(DictionaryForm(label: label, value: value))
            }
        }
        return result
    }

    // MARK: Helpers

    static func normalized(_ text: String) -> String {
        text.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static let entryColumns = "id, word, pos, gender, auxiliary, etymology, rank"

    private func entries(_ sql: String, _ arguments: [String]) -> [DictionaryEntry] {
        var result: [DictionaryEntry] = []
        query(sql, arguments) { statement in
            result.append(DictionaryEntry(
                id: sqlite3_column_int64(statement, 0),
                word: Self.text(statement, 1) ?? "",
                kind: EntryKind(rawValue: Self.text(statement, 2) ?? "") ?? .other,
                gender: Self.text(statement, 3),
                auxiliary: Self.text(statement, 4),
                etymology: Self.text(statement, 5),
                rank: Int(sqlite3_column_int(statement, 6))))
        }
        return result
    }

    private func query(_ sql: String, _ arguments: [String], row: (OpaquePointer?) -> Void) {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(statement) }
        for (index, argument) in arguments.enumerated() {
            // SQLITE_TRANSIENT: SQLite makes its own copy of the text.
            sqlite3_bind_text(statement, Int32(index + 1), argument, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        }
        while sqlite3_step(statement) == SQLITE_ROW { row(statement) }
    }

    private static func text(_ statement: OpaquePointer?, _ column: Int32) -> String? {
        sqlite3_column_text(statement, column).map { String(cString: $0) }
    }
}
