import SwiftUI
import UniformTypeIdentifiers

/// Choose or forget the vault, and see its words and sources.
struct VaultSheet: View {
    let model: VaultModel
    let sources: SourcesModel

    @Environment(\.dismiss) private var dismiss
    @Environment(CardsModel.self) private var cards
    @State private var isPicking = false
    @State private var shownWord: ShownWord?

    var body: some View {
        NavigationStack {
            List {
                statusSection
                if case .open(let url) = model.state {
                    WordsToDecideSection { shownWord = ShownWord(id: $0) }
                    SourcesSection(model: sources, vaultName: url.lastPathComponent)
                    DecidedWordsSection { shownWord = ShownWord(id: $0) }
                }
            }
            .navigationTitle("Vault")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Done") { dismiss() }
            }
            .wordPanel($shownWord, in: cards)
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result {
                model.choose(url)
            }
        }
    }

    @ViewBuilder private var statusSection: some View {
        Section {
            switch model.state {
            case .none:
                Text("No vault is open. Choose the folder of your Obsidian vault in iCloud Drive.")
                Button("Choose vault folder") { isPicking = true }
            case .open(let url):
                Label(url.lastPathComponent, systemImage: "folder")
                Button("Forget vault", role: .destructive) { model.forget() }
            case .unavailable(let reason):
                Text(reason)
                Button("Choose vault folder") { isPicking = true }
                Button("Forget vault", role: .destructive) { model.forget() }
            }
            if !model.message.isEmpty {
                Text(model.message).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}
