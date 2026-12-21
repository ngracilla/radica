import SwiftUI
import UniformTypeIdentifiers

/// Choose or forget the vault, and see its notes.
struct VaultSheet: View {
    let model: VaultModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var isPicking = false
    @State private var sources = SourcesModel()

    var body: some View {
        NavigationStack {
            List {
                statusSection
                if case .open(let url) = model.state {
                    SourcesSection(model: sources, vaultName: url.lastPathComponent)
                    notesSection
                }
            }
            .navigationTitle("Vault")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Done") { dismiss() }
            }
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result {
                model.choose(url)
                Task { await model.refresh() }
            }
        }
        .task(id: model.vaultURL) {
            await model.refresh()
            if let url = model.vaultURL {
                await sources.refresh(vault: url)
            } else {
                sources.forget()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task {
                await model.refresh()
                if let url = model.vaultURL { await sources.refresh(vault: url) }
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

    private var notesSection: some View {
        Section("Notes (\(model.notes.count))") {
            Button("New note") { Task { await model.createNote() } }
            ForEach(model.notes) { note in
                NavigationLink(note.path) { VaultNoteView(url: note.url) }
            }
        }
    }
}
