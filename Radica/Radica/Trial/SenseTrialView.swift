#if DEBUG
import SwiftUI
import Translation
import UIKit

/// For each sentence the developer picks the right sense first, then sees what the model chose.
struct SenseTrialView: View {
    let sources: [Source]

    /// A new key for the second trial: the first one's answers, under "trialAnswers", are not read.
    private static let answersKey = "trialAnswersSecondRun"

    @Environment(\.hasRequestedLanguageData) private var hasRequestedLanguageData
    @State private var wordData = WordDataModel()
    @State private var items: [TrialItem] = []
    @State private var english: [String: [String]] = [:]
    @State private var results: [String: TrialResult] = [:]
    @State private var answers = UserDefaults.standard.dictionary(forKey: Self.answersKey) as? [String: Int] ?? [:]
    @State private var translation: TranslationSession.Configuration?
    @State private var translationMessage = ""
    @State private var languageMessage = ""
    /// Raised when the sentences are ready for the model.
    @State private var askCount = 0
    @State private var copied = false

    var body: some View {
        List {
            if let reason = SenseModel.unavailableReason {
                Text(reason)
            }
            Section("Results") {
                Text("Sentences: \(items.count). Model has answered: \(results.count).")
                if let failure = failures.first {
                    Text("The model failed \(failures.count) times: \(failure)")
                }
                if !languageMessage.isEmpty {
                    Text(languageMessage)
                }
                if !translationMessage.isEmpty {
                    Text(translationMessage)
                }
                Text(report).font(.footnote.monospaced())
                Button(copied ? "Copied" : "Copy results") {
                    UIPasteboard.general.string = report
                    copied = true
                }
            }
            ForEach(items) { item in
                Section(item.word) { row(item) }
            }
        }
        .multilineTextAlignment(.leading)
        .navigationTitle("Sense trial")
        .task(id: LoadRequest(sources: sources, hasRequestedLanguageData: hasRequestedLanguageData)) { await load() }
        .translationTask(translation) { session in
            await translate(with: session)
        }
        .task(id: askCount) {
            if askCount > 0 { await askModel() }
        }
    }

    private struct LoadRequest: Equatable {
        let sources: [Source]
        let hasRequestedLanguageData: Bool
    }

    private func load() async {
        #if !targetEnvironment(simulator)
        // Without the language data a word is looked up without its sentence, which can give the wrong entry.
        // Apple may never answer the request, so the tools themselves are tried until they can read Italian.
        let start = Date.now
        while !Self.canRead(\.kind) {
            let seconds = Int(Date.now.timeIntervalSince(start))
            languageMessage = "This iPhone cannot read Italian yet. Checked for \(seconds) s. "
                + (hasRequestedLanguageData ? "Apple has answered the request." : "Apple has not answered the request.")
            try? await Task.sleep(for: .seconds(2))
            if Task.isCancelled { return }
        }
        languageMessage = "Italian language data: part of speech yes, dictionary form \(Self.canRead(\.lemma) ? "yes" : "no")."
        #endif
        await wordData.load(sources.flatMap(\.highlights))
        guard !Task.isCancelled else { return }
        items = TrialItem.items(from: sources, enrichments: wordData.results)
        guard !items.isEmpty else { return }
        #if targetEnvironment(simulator)
        // The Simulator cannot translate.
        translationMessage = "No English in the Simulator."
        askCount += 1
        #else
        if translation == nil {
            translation = TranslationSession.Configuration(source: Locale.Language(identifier: "it"),
                                                           target: Locale.Language(identifier: "en"))
        } else {
            // Runs the translation again, for highlights that are new since the last time.
            translation?.invalidate()
        }
        #endif
    }

    /// Whether the language tools give this part of a reading for an invented Italian sentence.
    private static func canRead<Value>(_ part: KeyPath<WordReading, Value?>) -> Bool {
        let sentence = "Lei mi diede la colpa di tutto."
        return AppleLanguageTools().readings(in: sentence, range: sentence.startIndex..<sentence.endIndex)
            .contains { $0[keyPath: part] != nil }
    }

    private var failures: [String] {
        results.values.flatMap { [$0.italian.failure, $0.both?.failure].compactMap { $0 } }
    }

    private var report: String {
        TrialTally(items: items, answers: answers, results: results).report()
    }

    @ViewBuilder private func row(_ item: TrialItem) -> some View {
        Text(item.sentence)
        if answers[item.id] == nil {
            Text("Tap the definition that fits.").font(.footnote).foregroundStyle(.secondary)
        }
        ForEach(Array(item.senses.enumerated()), id: \.offset) { index, sense in
            Button { answer(item, index + 1) } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(index + 1). \(sense)")
                    if let line = english[item.id]?[index] {
                        Text(line).font(.footnote).foregroundStyle(.secondary)
                    }
                    marks(item, index + 1)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.primary)
        }
        Button { answer(item, 0) } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("None fits")
                marks(item, 0)
            }
        }
        if answers[item.id] != nil {
            if let failure = results[item.id]?.italian.failure ?? results[item.id]?.both?.failure {
                Text("The model failed: \(failure)").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    /// Who chose this sense; the model's choices show only after the developer's.
    @ViewBuilder private func marks(_ item: TrialItem, _ sense: Int) -> some View {
        if let mine = answers[item.id] {
            let result = results[item.id]
            let marks = [mine == sense ? "You" : nil,
                         result?.italian.sense == sense ? "Model (Italian)" : nil,
                         result?.both?.sense == sense ? "Model (both)" : nil].compactMap { $0 }
            if !marks.isEmpty {
                Text(marks.joined(separator: " · ")).font(.footnote.bold())
            }
        }
    }

    private func answer(_ item: TrialItem, _ sense: Int) {
        answers[item.id] = sense
        copied = false
        UserDefaults.standard.set(answers, forKey: Self.answersKey)
    }

    private func translate(with session: TranslationSession) async {
        translationMessage = ""
        do {
            for item in items where english[item.id] == nil {
                var lines: [String] = []
                for sense in item.senses {
                    lines.append(try await session.translate(sense).targetText)
                }
                english[item.id] = lines
            }
        } catch {
            translationMessage = "No English: \(error.localizedDescription)"
        }
        // The model waits for the translations, so both of its runs happen together.
        askCount += 1
    }

    private func askModel() async {
        guard SenseModel.unavailableReason == nil else { return }
        for item in items where results[item.id] == nil {
            let italian = await SenseModel.choose(item, english: nil)
            var both: TrialChoice?
            if let lines = english[item.id] {
                both = await SenseModel.choose(item, english: lines)
            }
            if Task.isCancelled { return }
            results[item.id] = TrialResult(italian: italian, both: both)
        }
    }
}
#endif
