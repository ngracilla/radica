import Foundation
import Observation

/// The word data for the highlights of one source, worked out in the background and not saved.
@Observable
final class WordDataModel {
    enum State {
        case idle
        /// The app was built without the dictionary file.
        case dictionaryNotInstalled
        case working
        case ready([Highlight: Enrichment])
    }

    private(set) var state: State = .idle
    /// The last finished results, kept while a new load runs so the screen does not blank.
    private(set) var results: [Highlight: Enrichment] = [:]
    private let dictionary: WordDictionary?

    /// Uses the dictionary inside the app unless another is given (nil stands for a missing file).
    init(dictionary: WordDictionary? = WordDictionary.bundled) {
        self.dictionary = dictionary
    }

    /// Works out the word data for `highlights`; later calls replace earlier results.
    func load(_ highlights: [Highlight]) async {
        guard let dictionary else {
            state = .dictionaryNotInstalled
            return
        }
        state = .working
        let result = await Task.detached(priority: .userInitiated) {
            let tools = AppleLanguageTools()
            var result: [Highlight: Enrichment] = [:]
            for highlight in highlights where result[highlight] == nil {
                if Task.isCancelled { return [:] as [Highlight: Enrichment] }
                result[highlight] = Enricher.enrich(highlight, tools: tools, in: dictionary)
            }
            return result
        }.value
        guard !Task.isCancelled else { return }
        results = result
        state = .ready(result)
    }

    func enrichment(for highlight: Highlight) -> Enrichment? {
        results[highlight]
    }
}
