import Foundation

/// A small table of a word's forms.
nonisolated struct FormTable: Equatable {
    struct Row: Equatable {
        let label: String
        let values: [String]
    }

    let columns: [String]
    let rows: [Row]
}

/// Lays out the labelled forms of a word as the tables of the "Forme" tab.
nonisolated enum FormTables {
    private static let people = [("io", "io"), ("tu", "tu"), ("lui/lei", "lui, lei"), ("noi", "noi"), ("voi", "voi"), ("loro", "loro")]

    /// The verb forms shown first: the present tense and the past participle.
    static func chosenVerbForms(_ forms: [WordForm]) -> [FormTable] {
        [tenses(["presente"], forms), single([("participio passato", "part. passato")], forms)].compactMap { $0 }
    }

    static func allVerbForms(_ forms: [WordForm]) -> [FormTable] {
        let others = [("gerundio", "gerundio"), ("participio presente", "part. presente"), ("participio passato", "part. passato")]
        return [tenses(["presente", "imperfetto"], forms), single(others, forms)].compactMap { $0 }
    }

    /// Gender in rows and number in columns; a column or row without any form is left out.
    /// The dictionary does not list the headword among its forms, so it fills its own singular.
    static func nominalForms(_ forms: [WordForm], headword: String, partOfSpeech: PartOfSpeech, gender: Gender?) -> [FormTable] {
        guard !forms.isEmpty else { return [] }
        var forms = forms
        let gendered = forms.contains { $0.label.hasPrefix("maschile") || $0.label.hasPrefix("femminile") }
        let own: String? = if !gendered {
            "singolare"
        } else {
            // The dictionary gives adjectives no gender: their headword is the masculine.
            switch partOfSpeech == .adjective ? .masculine : gender {
            case .masculine: "maschile singolare"
            case .feminine: "femminile singolare"
            case nil: nil
            }
        }
        if let own, !forms.contains(where: { $0.label == own }) {
            forms.append(WordForm(label: own, value: headword))
        }
        let columns = [("singolare", ["singolare"]), ("plurale", ["plurale"])]
        let rows = ["maschile", "femminile", ""]
        func value(_ gender: String, _ number: String) -> String {
            joined(gender.isEmpty ? number : "\(gender) \(number)", forms)
        }
        let used = columns.map(\.0).filter { number in rows.contains { !value($0, number).isEmpty } }
        let table = rows.compactMap { gender -> FormTable.Row? in
            let values = used.map { value(gender, $0) }
            return values.allSatisfy(\.isEmpty) ? nil : FormTable.Row(label: gender, values: values)
        }
        return table.isEmpty ? [] : [FormTable(columns: used, rows: table)]
    }

    private static func tenses(_ names: [String], _ forms: [WordForm]) -> FormTable? {
        let used = names.filter { name in people.contains { !joined("\(name) (\($0.0))", forms).isEmpty } }
        let rows = people.compactMap { person -> FormTable.Row? in
            let values = used.map { joined("\($0) (\(person.0))", forms) }
            return values.allSatisfy(\.isEmpty) ? nil : FormTable.Row(label: person.1, values: values)
        }
        return rows.isEmpty ? nil : FormTable(columns: used, rows: rows)
    }

    private static func single(_ names: [(label: String, short: String)], _ forms: [WordForm]) -> FormTable? {
        let rows = names.compactMap { name -> FormTable.Row? in
            let value = joined(name.label, forms)
            return value.isEmpty ? nil : FormTable.Row(label: name.short, values: [value])
        }
        return rows.isEmpty ? nil : FormTable(columns: ["forma"], rows: rows)
    }

    private static func joined(_ label: String, _ forms: [WordForm]) -> String {
        forms.filter { $0.label == label }.map(\.value).joined(separator: ", ")
    }
}
