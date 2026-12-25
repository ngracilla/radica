import Foundation
import Testing
@testable import Radica

@MainActor
struct WordDataModelTests {
    private let highlight = Highlight(text: "gatti", sentence: "Due ==gatti== qui.", paragraph: "", blockKind: .paragraph, blockID: nil, occurrence: 1)

    @Test func withoutTheDictionaryFileTheModelSaysSo() async {
        let model = WordDataModel(dictionary: nil)
        await model.load([highlight])
        guard case .dictionaryNotInstalled = model.state else { Issue.record("wrong state"); return }
        #expect(model.enrichment(for: highlight) == nil)
    }

    @Test func withTheDictionaryEveryHighlightGetsAResult() async throws {
        let dictionary = try FixtureDictionary.make([.init(word: "gatto", kind: "noun", seenAs: [("gatti", "morphit")])])
        let model = WordDataModel(dictionary: dictionary)
        await model.load([highlight])
        // Apple's language data may be missing in the Simulator; the highlight is listed either way.
        let result = try #require(model.enrichment(for: highlight))
        #expect(result.example.sentence == "Due gatti qui.")
    }

    @Test func earlierResultsStayDuringASecondLoad() async throws {
        let dictionary = try FixtureDictionary.make([.init(word: "gatto", kind: "noun", seenAs: [("gatti", "morphit")])])
        let model = WordDataModel(dictionary: dictionary)
        await model.load([highlight])

        // A cancelled load stops before it has results, which is how a load in progress looks.
        let second = Task { await model.load([]) }
        second.cancel()
        await second.value
        guard case .working = model.state else { Issue.record("wrong state"); return }
        #expect(model.enrichment(for: highlight) != nil)
    }
}
