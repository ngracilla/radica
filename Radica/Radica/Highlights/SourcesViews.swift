import SwiftUI
import UIKit

/// The sources section of the vault sheet.
struct SourcesSection: View {
    let model: SourcesModel
    let vaultName: String

    var body: some View {
        Section("Sources") {
            switch model.state {
            case .idle:
                ProgressView()
            case .noSourcesFolder:
                Text("No sources yet. Clip a page with the Web Clipper into a folder named sources at the top of the vault.")
                    .font(.footnote)
            case .ready:
                if model.sources.isEmpty {
                    Text("The sources folder has no notes yet.").font(.footnote)
                }
                ForEach(model.sources) { source in
                    NavigationLink {
                        SourceView(model: model, sourceID: source.id, vaultName: vaultName)
                    } label: {
                        SourceRow(source: source)
                    }
                }
            }
        }
    }
}

private struct SourceRow: View {
    let source: Source

    var body: some View {
        HStack {
            Text(source.note.url.deletingPathExtension().lastPathComponent).lineLimit(2)
            Spacer()
            switch source.state {
            case .ready:
                if source.isProcessed {
                    Image(systemName: "checkmark.circle").foregroundStyle(.secondary).accessibilityLabel("Processed")
                }
                Text("\(source.highlights.count)").foregroundStyle(.secondary)
            case .downloading: Text("downloading").font(.footnote).foregroundStyle(.secondary)
            case .unreadable: Text("unreadable").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

/// The word whose panel is open.
private struct ShownWord: Identifiable {
    let id: Word.ID
}

/// One source: its highlights with their sentences. It follows the model, so a rescan updates it.
struct SourceView: View {
    let model: SourcesModel
    let sourceID: URL
    let vaultName: String
    @Environment(CardsModel.self) private var cards

    @State private var message = ""
    @State private var shownWord: ShownWord?

    private var source: Source? { model.sources.first { $0.id == sourceID } }

    var body: some View {
        if let source {
            content(source)
        } else {
            Text("This note is no longer in sources.").font(.footnote)
        }
    }

    private func content(_ source: Source) -> some View {
        List {
            Section {
                Button("Open in Obsidian") { Task { await open(source) } }
                if source.state == .ready {
                    Text(Self.processedText(source)).font(.footnote).foregroundStyle(.secondary)
                }
                if !message.isEmpty {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
                switch source.state {
                case .downloading: Text("Downloading from iCloud…").font(.footnote)
                case .unreadable(let reason): Text("Could not read this note: \(reason)").font(.footnote)
                case .ready: EmptyView()
                }
            }
            Section("Highlights (\(source.highlights.count))") {
                if source.highlights.isEmpty, source.state == .ready {
                    Text("No highlights in this note.").font(.footnote)
                }
                if cards.dictionaryMissing {
                    Text("The dictionary is not installed, so there is no word data.").font(.footnote).foregroundStyle(.secondary)
                }
                ForEach(Array(source.highlights.enumerated()), id: \.offset) { _, highlight in
                    VStack(alignment: .leading, spacing: 6) {
                        // Tapping the sentence opens its paragraph; one without a block id opens the note.
                        // Tap gestures, not buttons: two buttons in one list row both take the row's taps.
                        VStack(alignment: .leading, spacing: 4) {
                            Text(highlight.text).font(.headline)
                            Text(Self.emphasized(highlight.sentence)).font(.subheadline)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                        .onTapGesture { Task { await open(source, blockID: highlight.blockID) } }
                        .accessibilityAddTraits(.isButton)
                        wordLine(of: highlight, in: source)
                    }
                }
            }
        }
        .sheet(item: $shownWord) { shown in
            // The same word as on its card, so a choice made here or there shows in both.
            if let word = cards.words.first(where: { $0.id == shown.id }) {
                WordDetailView(word: word)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(Color.cardBackground)
            }
        }
        .navigationTitle(source.note.url.deletingPathExtension().lastPathComponent)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// What a source's screen says about a highlight's word.
    struct WordLine: Equatable {
        let title: String
        let detail: String?
        /// The card whose panel it opens.
        let wordID: Word.ID?
    }

    /// The word and meaning chosen for a highlight, or else the dictionary form and first definition.
    static func line(_ enrichment: Enrichment?, place: WordCards.Place?, words: [Word]) -> WordLine? {
        if let place, let definition = place.definition, let word = words.first(where: { $0.id == place.wordID }) {
            return WordLine(title: formText(word.lemma, auxiliary: word.auxiliary), detail: definition, wordID: place.wordID)
        }
        guard let enrichment else { return nil }
        switch enrichment.status {
        case .found:
            return WordLine(title: dictionaryFormText(enrichment), detail: enrichment.definition ?? "No definition in the dictionary",
                            wordID: place?.wordID)
        case .unconfirmed: return WordLine(title: "\(enrichment.lemma) · Unconfirmed", detail: nil, wordID: place?.wordID)
        case .notFound: return WordLine(title: "Couldn't find this one", detail: nil, wordID: place?.wordID)
        }
    }

    @ViewBuilder
    private func wordLine(of highlight: Highlight, in source: Source) -> some View {
        if let line = Self.line(cards.enrichment(for: highlight), place: cards.place(of: highlight, in: source), words: cards.words) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    if let detail = line.detail {
                        Text(line.title).font(.subheadline.bold())
                        Text(detail).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                    } else {
                        Text(line.title).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if line.wordID != nil {
                    Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.tertiary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { shownWord = line.wordID.map(ShownWord.init) }
            .accessibilityAddTraits(line.wordID == nil ? [] : .isButton)
        }
    }

    static func dictionaryFormText(_ enrichment: Enrichment) -> String {
        formText(enrichment.lemma, auxiliary: enrichment.kind == .verb ? enrichment.auxiliary : nil)
    }

    private static func formText(_ lemma: String, auxiliary: String?) -> String {
        guard let auxiliary else { return lemma }
        return "\(lemma) · \(auxiliary.replacingOccurrences(of: ",", with: " / "))"
    }

    private func open(_ source: Source, blockID: String? = nil) async {
        guard let url = ObsidianLink.url(vault: vaultName, notePath: source.note.path, blockID: blockID) else {
            message = "Could not make an address for this note."
            return
        }
        if await UIApplication.shared.open(url) {
            message = ""
        } else {
            message = "Obsidian could not be opened. Is it installed, and is the vault called \(vaultName)?"
        }
    }

    static func processedText(_ source: Source) -> String {
        if let date = source.processedAt {
            return "Processed \(date.formatted(date: .abbreviated, time: .shortened))"
        }
        return source.needsProcessing ? "Not processed yet. It is processed once the note has been quiet for a few minutes."
                                      : "Not processed"
    }

    /// The sentence with the text between `==` marks in bold and the marks themselves left out.
    static func emphasized(_ sentence: String) -> AttributedString {
        var result = AttributedString()
        for (index, part) in sentence.components(separatedBy: "==").enumerated() {
            var piece = AttributedString(part)
            if index % 2 == 1 { piece.font = .subheadline.bold() }
            result += piece
        }
        return result
    }
}
