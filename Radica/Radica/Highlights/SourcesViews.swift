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

/// One source: its highlights with their sentences. It follows the model, so a rescan updates it.
struct SourceView: View {
    let model: SourcesModel
    let sourceID: URL
    let vaultName: String

    @State private var message = ""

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
                ForEach(Array(source.highlights.enumerated()), id: \.offset) { _, highlight in
                    // Tapping a highlight opens its paragraph; one without a block id opens the note.
                    Button { Task { await open(source, blockID: highlight.blockID) } } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(highlight.text).font(.headline)
                            Text(Self.emphasized(highlight.sentence)).font(.subheadline)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle(source.note.url.deletingPathExtension().lastPathComponent)
        .navigationBarTitleDisplayMode(.inline)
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
