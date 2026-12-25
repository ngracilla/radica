import Testing
@testable import Radica

struct FormTablesTests {
    private let verb = [
        WordForm(label: "gerundio", value: "aggiornando"), WordForm(label: "participio passato", value: "aggiornato"),
        WordForm(label: "presente (io)", value: "aggiorno"), WordForm(label: "presente (lui/lei)", value: "aggiorna"),
        WordForm(label: "imperfetto (io)", value: "aggiornavo"),
    ]

    @Test func theChosenVerbFormsArePresentAndPastParticiple() {
        #expect(FormTables.chosenVerbForms(verb) == [
            FormTable(columns: ["presente"], rows: [.init(label: "io", values: ["aggiorno"]), .init(label: "lui, lei", values: ["aggiorna"])]),
            FormTable(columns: ["forma"], rows: [.init(label: "part. passato", values: ["aggiornato"])]),
        ])
    }

    @Test func allVerbFormsAddTheImperfectAndTheOtherForms() {
        let tables = FormTables.allVerbForms(verb)
        #expect(tables.first?.columns == ["presente", "imperfetto"])
        #expect(tables.first?.rows.first == .init(label: "io", values: ["aggiorno", "aggiornavo"]))
        #expect(tables.last?.rows.map(\.label) == ["gerundio", "part. passato"])
    }

    @Test func nounFormsAreRowsByGenderAndColumnsByNumber() {
        let forms = [("maschile singolare", "gatto"), ("femminile singolare", "gatta"), ("maschile plurale", "gatti"), ("femminile plurale", "gatte")]
            .map { WordForm(label: $0.0, value: $0.1) }
        #expect(FormTables.nominalForms(forms, headword: "gatto", gender: .masculine) == [FormTable(columns: ["singolare", "plurale"], rows: [
            .init(label: "maschile", values: ["gatto", "gatti"]), .init(label: "femminile", values: ["gatta", "gatte"]),
        ])])
    }

    @Test func theHeadwordFillsItsOwnSingular() {
        let forms = [("femminile singolare", "gatta"), ("maschile plurale", "gatti")].map { WordForm(label: $0.0, value: $0.1) }
        #expect(FormTables.nominalForms(forms, headword: "gatto", gender: .masculine).first?.rows.first
                == .init(label: "maschile", values: ["gatto", "gatti"]))
    }

    @Test func aPluralAloneStandsBesideTheHeadword() {
        #expect(FormTables.nominalForms([WordForm(label: "plurale", value: "radici")], headword: "radice", gender: .feminine)
                == [FormTable(columns: ["singolare", "plurale"], rows: [.init(label: "", values: ["radice", "radici"])])])
        #expect(FormTables.nominalForms([], headword: "radice", gender: .feminine).isEmpty)
    }
}
