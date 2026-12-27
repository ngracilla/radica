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

    @Test func adjectiveFormsAreRowsByGenderAndColumnsByNumber() {
        let forms = [("maschile singolare", "sapido"), ("femminile singolare", "sapida"), ("maschile plurale", "sapidi"), ("femminile plurale", "sapide")]
            .map { WordForm(label: $0.0, value: $0.1) }
        #expect(FormTables.adjectiveForms(forms, headword: "sapido") == [FormTable(columns: ["singolare", "plurale"], rows: [
            .init(label: "maschile", values: ["sapido", "sapidi"]), .init(label: "femminile", values: ["sapida", "sapide"]),
        ])])
    }

    @Test func aPluralAloneStandsBesideTheHeadword() {
        #expect(FormTables.adjectiveForms([WordForm(label: "plurale", value: "verdi")], headword: "verde")
                == [FormTable(columns: ["singolare", "plurale"], rows: [.init(label: "", values: ["verde", "verdi"])])])
        #expect(FormTables.adjectiveForms([], headword: "verde").isEmpty)
    }

    @Test func anAdjectiveHeadwordIsTheMasculineSingular() {
        let forms = [("femminile singolare", "sapida"), ("maschile plurale", "sapidi"), ("femminile plurale", "sapide")]
            .map { WordForm(label: $0.0, value: $0.1) }
        #expect(FormTables.adjectiveForms(forms, headword: "sapido").first?.rows.first
                == .init(label: "maschile", values: ["sapido", "sapidi"]))
    }
}
