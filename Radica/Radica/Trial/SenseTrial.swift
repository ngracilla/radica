#if DEBUG
import Foundation
import FoundationModels

/// A temporary trial: can Apple's on-device model choose the sense a sentence uses? Issue #62.
nonisolated struct TrialItem: Identifiable, Hashable, Sendable {
    /// The same across launches while the highlight and its definitions are the same, so answers are kept.
    /// An answer is a definition's number, so other definitions make another item, without an answer.
    let id: String
    let word: String
    let lemma: String
    let sentence: String
    /// Italian definitions, in the dictionary's order. There are always at least two.
    let senses: [String]

    static func items(from sources: [Source], enrichments: [Highlight: Enrichment]) -> [TrialItem] {
        var seen = Set<String>()
        var result: [TrialItem] = []
        for source in sources {
            for highlight in source.highlights {
                guard let data = enrichments[highlight], data.status == .found, let first = data.definition,
                      !data.otherSenses.isEmpty else { continue }
                let senses = [first] + data.otherSenses
                let id = ([source.note.path, highlight.text, highlight.plainSentence, data.lemma] + senses).joined(separator: "|")
                guard seen.insert(id).inserted else { continue }
                result.append(TrialItem(id: id, word: highlight.text, lemma: data.lemma,
                                        sentence: highlight.plainSentence, senses: senses))
            }
        }
        return result
    }
}

/// Sense numbers start at 1; 0 means that no sense fits.
nonisolated struct TrialChoice: Hashable, Sendable {
    let sense: Int?
    let seconds: Double
    var failure: String? = nil
}

nonisolated struct TrialResult: Hashable, Sendable {
    let italian: TrialChoice
    /// Nil when there is no translation.
    let both: TrialChoice?
}

@Generable
nonisolated struct SenseAnswer {
    @Guide(description: "The number of the definition that matches the meaning in the sentence, or 0 if none of them does")
    var number: Int
}

nonisolated enum SenseModel {
    static var unavailableReason: String? {
        switch SystemLanguageModel.default.availability {
        case .available: nil
        case .unavailable(let reason): "The model is not available: \(reason)"
        }
    }

    static func prompt(for item: TrialItem, english: [String]?) -> String {
        var lines = ["Sentence (Italian): \(item.sentence)", "Word: \(item.word) (\(item.lemma))", "Definitions:"]
        for (index, sense) in item.senses.enumerated() {
            let translation = english.map { " (English: \($0[index]))" } ?? ""
            lines.append("\(index + 1). \(sense)\(translation)")
        }
        lines.append("Which definition is the word used with in this sentence? Answer 0 if none fits.")
        return lines.joined(separator: "\n")
    }

    static func choose(_ item: TrialItem, english: [String]?) async -> TrialChoice {
        let start = Date.now
        do {
            // A new session each time, so one sentence cannot influence the next.
            let session = LanguageModelSession(instructions: "You choose the dictionary definition that fits how an Italian word is used in a sentence.")
            let answer = try await session.respond(to: prompt(for: item, english: english), generating: SenseAnswer.self,
                                                   options: GenerationOptions(samplingMode: .greedy))
            let number = answer.content.number
            return TrialChoice(sense: (0...item.senses.count).contains(number) ? number : nil,
                               seconds: Date.now.timeIntervalSince(start))
        } catch {
            return TrialChoice(sense: nil, seconds: Date.now.timeIntervalSince(start), failure: error.localizedDescription)
        }
    }
}

/// The counts of the trial, over the sentences the developer has judged.
nonisolated struct TrialTally: Equatable {
    var judged = 0
    var firstRight = 0
    var italianRight = 0
    var bothRight = 0
    var bothRun = 0
    var noneFits = 0
    var italianNoneRight = 0
    var bothNoneRight = 0
    var seconds = 0.0
    var runs = 0

    init(items: [TrialItem], answers: [String: Int], results: [String: TrialResult]) {
        for item in items {
            guard let answer = answers[item.id], let result = results[item.id] else { continue }
            judged += 1
            if answer == 1 { firstRight += 1 }
            if answer == 0 { noneFits += 1 }
            if result.italian.sense == answer {
                italianRight += 1
                if answer == 0 { italianNoneRight += 1 }
            }
            seconds += result.italian.seconds
            runs += 1
            if let both = result.both {
                bothRun += 1
                if both.sense == answer {
                    bothRight += 1
                    if answer == 0 { bothNoneRight += 1 }
                }
                seconds += both.seconds
                runs += 1
            }
        }
    }

    /// Counts only, so the text can be posted in public.
    func report() -> String {
        """
        Judged: \(judged)
        First sense right: \(firstRight)/\(judged)
        Model, Italian only: \(italianRight)/\(judged)
        Model, Italian and English: \(bothRight)/\(bothRun)
        None fits: \(noneFits); model said so: \(italianNoneRight) (Italian), \(bothNoneRight) (both)
        Average seconds for a choice: \(runs == 0 ? "-" : String(format: "%.1f", seconds / Double(runs)))
        """
    }
}
#endif
