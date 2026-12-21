import SwiftUI

/// One note: its text, editable, with a message about what happened to it.
struct VaultNoteView: View {
    @State private var editing: NoteEditing
    @Environment(\.scenePhase) private var scenePhase

    init(url: URL) {
        _editing = State(initialValue: NoteEditing(url: url))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !editing.message.isEmpty {
                Text(editing.message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }
            if editing.phase == .downloading || editing.phase == .loading {
                ProgressView().frame(maxWidth: .infinity)
            }
            TextEditor(text: $editing.text)
                .font(.body.monospaced())
                .autocorrectionDisabled()
                .disabled(editing.phase != .ready)
                .padding(.horizontal)
        }
        .navigationTitle(editing.url.deletingPathExtension().lastPathComponent)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Save") { Task { await editing.save() } }
                .disabled(editing.phase != .ready || !editing.hasUnsavedChanges)
            Menu("More", systemImage: "ellipsis.circle") {
                Button("Add property") {
                    editing.setProperty("radica_checked", to: VaultFiles.stamp())
                }
                .disabled(editing.phase != .ready)
                Button("Load again") { Task { await editing.load() } }
            }
        }
        .task { await editing.load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await editing.checkForOutsideChanges() } }
        }
    }
}
