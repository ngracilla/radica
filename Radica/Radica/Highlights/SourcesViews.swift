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
                        SourceView(source: source, vaultName: vaultName)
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
            case .ready: Text("\(source.highlights.count)").foregroundStyle(.secondary)
            case .downloading: Text("downloading").font(.footnote).foregroundStyle(.secondary)
            case .unreadable: Text("unreadable").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

/// One source: its highlights with their sentences.
struct SourceView: View {
    let source: Source
    let vaultName: String

    @State private var message = ""

    var body: some View {
        List {
            Section {
                Button("Open in Obsidian") { Task { await openInObsidian() } }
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
                    VStack(alignment: .leading, spacing: 4) {
                        Text(highlight.text).font(.headline)
                        Text(Self.emphasized(highlight.sentence, highlight.text)).font(.subheadline)
                    }
                }
            }
        }
        .navigationTitle(source.note.url.deletingPathExtension().lastPathComponent)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func openInObsidian() async {
        guard let url = ObsidianLink.url(vault: vaultName, notePath: source.note.path) else {
            message = "Could not make an address for this note."
            return
        }
        if await UIApplication.shared.open(url) {
            message = ""
        } else {
            message = "Obsidian could not be opened. Is it installed, and is the vault called \(vaultName)?"
        }
    }

    /// The sentence with the highlighted words in bold.
    static func emphasized(_ sentence: String, _ text: String) -> AttributedString {
        var result = AttributedString(sentence)
        if let range = result.range(of: text) {
            result[range].font = .subheadline.bold()
        }
        return result
    }
}
