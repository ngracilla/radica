import Testing
@testable import Radica

struct NounFormsTests {
    @Test(arguments: [
        ("bosco", Gender.masculine, false, "il bosco"), ("boschi", .masculine, true, "i boschi"),
        ("studente", .masculine, false, "lo studente"), ("studenti", .masculine, true, "gli studenti"),
        ("sale", .masculine, false, "il sale"), ("zio", .masculine, false, "lo zio"),
        ("gnocco", .masculine, false, "lo gnocco"), ("pterodattilo", .masculine, false, "lo pterodattilo"),
        ("amico", .masculine, false, "l'amico"), ("amici", .masculine, true, "gli amici"),
        ("hotel", .masculine, false, "l'hotel"), ("hotel", .masculine, true, "gli hotel"),
        ("iato", .masculine, false, "lo iato"), ("iati", .masculine, true, "gli iati"),
        ("dio", .masculine, false, "il dio"), ("dèi", .masculine, true, "gli dèi"),
        ("gazza", .feminine, false, "la gazza"), ("gazze", .feminine, true, "le gazze"),
        ("strada", .feminine, false, "la strada"), ("isola", .feminine, false, "l'isola"), ("isole", .feminine, true, "le isole"),
        ("iena", .feminine, false, "la iena"), ("Èva", .feminine, false, "l'Èva"),
    ])
    func theArticleFitsTheSpelling(form: String, gender: Gender, isPlural: Bool, expected: String) {
        #expect(ItalianFunctionWords.withArticle(form, gender: gender, isPlural: isPlural) == expected)
    }

    struct Noun: Sendable, CustomTestStringConvertible {
        let headword: String
        let genders: [Gender]
        let forms: [(String, String)]
        let lines: [String]
        var testDescription: String { headword }
    }

    static let nouns: [Noun] = [
        .init(headword: "radice", genders: [.feminine], forms: [("pl", "radici")], lines: ["la radice, le radici"]),
        .init(headword: "gatto", genders: [.masculine], forms: [("f-sg", "gatta"), ("m-pl", "gatti"), ("f-pl", "gatte")],
              lines: ["il gatto, i gatti", "la gatta, le gatte"]),
        .init(headword: "sarta", genders: [.feminine], forms: [("m-sg", "sarto"), ("m-pl", "sarti"), ("f-pl", "sarte")],
              lines: ["il sarto, i sarti", "la sarta, le sarte"]),
        .init(headword: "cantante", genders: [.masculine, .feminine], forms: [("m-pl", "cantanti"), ("f-pl", "cantanti")],
              lines: ["il cantante, i cantanti", "la cantante, le cantanti"]),
        .init(headword: "inglese", genders: [.masculine, .feminine], forms: [("pl", "inglesi")],
              lines: ["l'inglese, gli inglesi", "l'inglese, le inglesi"]),
        .init(headword: "signore", genders: [.masculine], forms: [("f-sg", "signora"), ("m-pl", "signori")],
              lines: ["il signore, i signori", "la signora"]),
        .init(headword: "zar", genders: [.masculine], forms: [("f-sg", "zarina"), ("f-pl", "zarine")],
              lines: ["lo zar", "la zarina, le zarine"]),
        .init(headword: "swahili", genders: [], forms: [("pl", "inv")], lines: ["swahili, swahili"]),
        .init(headword: "benefirma", genders: [.feminine], forms: [("pl", "\"inv\"")], lines: ["la benefirma, le benefirma"]),
        .init(headword: "invasione", genders: [.feminine], forms: [("pl", "invasioni")], lines: ["l'invasione, le invasioni"]),
        .init(headword: "osso", genders: [.masculine], forms: [("pl", "ossi"), ("pl", "ossa")],
              lines: ["l'osso, le ossa / gli ossi"]),
        .init(headword: "uovo", genders: [.masculine], forms: [("pl", "uova")], lines: ["l'uovo, le uova"]),
        .init(headword: "bottiglia", genders: [], forms: [("pl", "bottiglie")], lines: ["bottiglia, bottiglie"]),
        .init(headword: "imprenditori", genders: [.masculine],
              forms: [("m-sg", "imprenditore"), ("f-sg", "imprenditrice"), ("f-pl", "imprenditrici")],
              lines: ["l'imprenditore, gli imprenditori", "l'imprenditrice, le imprenditrici"]),
        .init(headword: "somaro", genders: [], forms: [("f-sg", "somara"), ("m-pl", "somari"), ("f-pl", "somare")],
              lines: ["il somaro, i somari", "la somara, le somare"]),
        .init(headword: "consumista", genders: [.masculine, .feminine], forms: [("pl", "consumiste"), ("pl", "consumisti")],
              lines: ["il consumista, i consumisti", "la consumista, le consumiste"]),
        .init(headword: "qualcuno", genders: [.masculine, .feminine], forms: [("f-sg", "qualcuna"), ("m-pl", "...."), ("f-pl", "...")],
              lines: ["il qualcuno", "la qualcuna"]),
        .init(headword: "signore", genders: [], forms: [("f-sg", "signora"), ("pl", "signori")], lines: ["signore, signori", "la signora"]),
        .init(headword: "gatto", genders: [.masculine, .feminine], forms: [("m-sg", "gatto"), ("f-sg", "gatta"), ("m-pl", "gatti")],
              lines: ["il gatto, i gatti", "la gatta"]),
        .init(headword: "latte", genders: [.masculine], forms: [], lines: []),
    ]

    @Test(arguments: nouns)
    func aNounHasOneLineForEachGender(noun: Noun) {
        let forms = ItalianFormLabels.labelled(noun.forms.map { DictionaryForm(label: $0.0, value: $0.1) }, kind: .noun)
        #expect(NounForms.lines(forms, headword: noun.headword, genders: noun.genders) == noun.lines)
    }
}
