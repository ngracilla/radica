#if DEBUG
import SwiftUI
import Translation
import UIKit

/// For each sentence the developer picks the right sense first, then sees what the model chose.
struct SenseTrialView: View {
    let sources: [Source]

    @State private var wordData = WordDataModel()
    @State private var items: [TrialItem] = []
    @State private var english: [String: [String]] = [:]
    @State private var results: [String: TrialResult] = [:]
    @State private var answers = UserDefaults.standard.dictionary(forKey: "trialAnswers") as? [String: Int] ?? [:]
    @State private var odd = Set(UserDefaults.standard.stringArray(forKey: "trialOdd") ?? [])
    @State private var translation: TranslationSession.Configuration?
    @State private var translationMessage = ""
    @State private var readyToAsk = false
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
        .task(id: sources) {
            let highlights = sources.flatMap(\.highlights)
            await wordData.load(highlights)
            items = TrialItem.items(from: sources, enrichments: wordData.results)
            guard !items.isEmpty else { return }
            #if targetEnvironment(simulator)
            // The Simulator cannot translate.
            translationMessage = "No English in the Simulator."
            readyToAsk = true
            #else
            translation = TranslationSession.Configuration(source: Locale.Language(identifier: "it"),
                                                           target: Locale.Language(identifier: "en"))
            #endif
        }
        .translationTask(translation) { session in
            await translate(with: session)
        }
        .task(id: readyToAsk) {
            if readyToAsk { await askModel() }
        }
    }

    private var failures: [String] {
        results.values.flatMap { [$0.italian.failure, $0.both?.failure].compactMap { $0 } }
    }

    private var report: String {
        let senses = items.flatMap { item in item.senses.indices.map { "\(item.id)|\($0)" } }
        let translated = items.reduce(0) { $0 + (english[$1.id]?.count ?? 0) }
        return TrialTally(items: items, answers: answers, results: results)
            .report(oddTranslations: senses.filter(odd.contains).count, translations: translated)
    }

    @ViewBuilder private func row(_ item: TrialItem) -> some View {
        Text(item.sentence)
        if answers[item.id] == nil {
            Text("Tap the definition that fits.").font(.footnote).foregroundStyle(.secondary)
        }
        ForEach(Array(item.senses.enumerated()), id: \.offset) { index, sense in
            HStack(alignment: .top) {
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
                if english[item.id] != nil {
                    let key = "\(item.id)|\(index)"
                    Button { toggleOdd(key) } label: {
                        Image(systemName: odd.contains(key) ? "flag.fill" : "flag")
                    }
                    .accessibilityLabel("Odd translation")
                }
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
        UserDefaults.standard.set(answers, forKey: "trialAnswers")
    }

    private func toggleOdd(_ key: String) {
        if odd.remove(key) == nil { odd.insert(key) }
        copied = false
        UserDefaults.standard.set(Array(odd), forKey: "trialOdd")
    }

    private func translate(with session: TranslationSession) async {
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
        readyToAsk = true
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
