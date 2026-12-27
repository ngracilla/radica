import Foundation

/// Lays out a noun's forms as the lines of the "Forme" tab, such as *la radice, le radici*.
nonisolated enum NounForms {
    /// One line for each gender, the masculine first; a noun without a known gender is on a line without articles.
    static func lines(_ forms: [WordForm], headword: String, genders: [Gender]) -> [String] {
        guard !forms.isEmpty else { return [] }
        func values(_ label: String) -> [String] {
            var result: [String] = []
            for form in forms where form.label == label {
                guard let value = cleaned(form.value, headword: headword), !result.contains(value) else { continue }
                result.append(value)
            }
            return result
        }
        var singular: [Gender: [String]] = [.masculine: values("maschile singolare"), .feminine: values("femminile singolare")]
        var plural: [Gender: [String]] = [.masculine: values("maschile plurale"), .feminine: values("femminile plurale")]
        /// Plurals the dictionary gives without a gender.
        let shared = values("plurale")

        // Without a gender for the noun, forms of both genders show that it has both.
        // Forms of one gender do not say which is the noun's, so the noun itself has no article.
        let listed = [Gender.masculine, .feminine].filter { !singular[$0]!.isEmpty || !plural[$0]!.isEmpty }
        let own = genders.isEmpty && listed.count == 2 ? listed : genders
        let withoutArticles = own.isEmpty ? [line([headword], shared)] : []

        for gender in own where plural[gender]!.isEmpty {
            plural[gender] = own.count == 2 ? share(of: shared, for: gender) : shared
        }
        // The dictionary does not list the headword among the forms: it is the singular that is missing,
        // or the plural when every singular is listed, as for *imprenditori*.
        let missing = own.filter { singular[$0]!.isEmpty }
        if !missing.isEmpty {
            for gender in missing { singular[gender] = [headword] }
        } else if !singular.values.contains(where: { $0.contains(headword) }) {
            for gender in own where plural[gender]!.isEmpty {
                plural[gender] = [headword]
            }
        }

        return withoutArticles + [Gender.masculine, .feminine].compactMap { gender in
            let text = line(
                singular[gender]!.map { ItalianFunctionWords.withArticle($0, gender: gender, isPlural: false) },
                plural[gender]!.map {
                    // *L'uovo, le uova*: these plurals are feminine, and the dictionary does not say so.
                    let changesGender = gender == .masculine && headword.hasSuffix("o") && $0.hasSuffix("a")
                    return ItalianFunctionWords.withArticle($0, gender: changesGender ? .feminine : gender, isPlural: true)
                }
            )
            return text.isEmpty ? nil : text
        }
    }

    /// For a noun with both genders, *consumisti* is the masculine plural and *consumiste* the feminine.
    private static func share(of plurals: [String], for gender: Gender) -> [String] {
        guard plurals.contains(where: { $0.hasSuffix("i") }), plurals.contains(where: { $0.hasSuffix("e") }) else { return plurals }
        return plurals.filter { $0.hasSuffix(gender == .masculine ? "i" : "e") }
    }

    /// The form to show: the headword for the marker *inv*, and nil for a value without letters.
    private static func cleaned(_ value: String, headword: String) -> String? {
        guard value.contains(where: \.isLetter) else { return nil }
        let marker = value.trimmingCharacters(in: .letters.inverted).lowercased()
        return marker == "inv" ? headword : value
    }

    private static func line(_ singular: [String], _ plural: [String]) -> String {
        [singular, plural].filter { !$0.isEmpty }.map { $0.joined(separator: " / ") }.joined(separator: ", ")
    }
}
