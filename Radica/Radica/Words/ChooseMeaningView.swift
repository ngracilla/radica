import SwiftUI

/// Choosing the meaning of a word in one of the user's sentences.
struct ChooseMeaningView: View {
    let word: Word
    let name: WordName
    let example: WordExample
    /// Called once the choice is saved; true when the sentence moved to another word's card.
    let onSaved: (Bool) -> Void

    @Environment(WordFilesModel.self) private var files
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var options: MeaningOptions?
    @State private var typedForm = ""
    @State private var typed: [MeaningOptions.Group] = []
    @State private var ownDefinition = ""
    /// The word the user's own definition is saved under.
    @State private var ownName: String?
    @State private var isSaving = false
    @State private var message = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ExampleText.text(example, size: 24, textSize: textSize)
                    .font(AppFont.serif(size: 24, relativeTo: .body))
                    .fixedSize(horizontal: false, vertical: true)
                if let options {
                    group(options.current)
                    if !options.others.isEmpty {
                        Divider()
                        caption("Un'altra parola")
                        ForEach(options.others) { group($0) }
                    }
                    Divider()
                    typedSection
                    Divider()
                    ownSection(options)
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
        .disabled(isSaving)
        .foregroundStyle(Color.cardText)
        .background(Color.cardBackground)
        .navigationTitle("Scegli il significato")
        .navigationBarTitleDisplayMode(.inline)
        .alert(message, isPresented: Binding { !message.isEmpty } set: { if !$0 { message = "" } }) {
            Button("OK") {}
        }
        .task { options = await files.options(for: example, of: name) }
    }

    /// A word with its definitions, each a button that saves it.
    private func group(_ group: MeaningOptions.Group) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            caption(Self.title(group.name))
            if group.definitions.isEmpty {
                Text("Il dizionario non ha una definizione. Puoi scriverla qui sotto.")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(group.definitions, id: \.self) { definition in
                Button { save(definition, as: group.name) } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: "circle").font(.callout).foregroundStyle(Color.cardSecondaryText).accessibilityHidden(true)
                        Text(definition)
                            .font(AppFont.serif(size: 21, relativeTo: .body))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var typedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            caption("La parola è sbagliata? Scrivi la forma del dizionario")
            HStack(spacing: 12) {
                field("pentirsi", text: $typedForm)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit { Task { await search() } }
                Button("Cerca") { Task { await search() } }
                    .buttonStyle(.bordered)
                    .disabled(MarkdownText.oneLine(typedForm).isEmpty)
            }
            ForEach(typed) { group($0) }
        }
    }

    private func ownSection(_ options: MeaningOptions) -> some View {
        let names = ([options.current] + options.others + typed).map(\.name)
        let chosen = names.last { $0.key == ownName } ?? name
        return VStack(alignment: .leading, spacing: 12) {
            caption("Scrivi un significato")
            field("Il tuo significato", text: $ownDefinition, axis: .vertical)
            if Set(names.map(\.key)).count > 1 {
                Menu {
                    ForEach(DictionaryWords.uniqueNames(names), id: \.key) { name in
                        Button(Self.title(name)) { ownName = name.key }
                    }
                } label: {
                    HStack {
                        Text("Parola: \(Self.title(chosen))").multilineTextAlignment(.leading)
                        Image(systemName: "chevron.up.chevron.down").font(.footnote).accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                }
                .foregroundStyle(Color.cardText)
            }
            Button("Salva") { save(ownDefinition, as: chosen) }
                .buttonStyle(.bordered)
                .disabled(MarkdownText.oneLine(ownDefinition).isEmpty)
        }
    }

    private func field(_ prompt: String, text: Binding<String>, axis: Axis = .horizontal) -> some View {
        TextField(prompt, text: text, prompt: Text(prompt).foregroundStyle(Color.cardSecondaryText), axis: axis)
            .padding(12)
            .background(Color.cardText.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(Color.cardSecondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// The word with its abbreviation, such as `dare · v.`
    static func title(_ name: WordName) -> String {
        let word = Word(id: "", lemma: name.lemma, partOfSpeech: PartOfSpeech(name.kind), gender: Gender(name.gender), definition: nil)
        return word.partOfSpeechLabel.isEmpty ? name.lemma : "\(name.lemma) · \(word.partOfSpeechLabel)"
    }

    private func search() async {
        typed = await files.options(typed: typedForm)
        ownName = typed.first?.name.key
    }

    private func save(_ definition: String, as name: WordName) {
        guard !isSaving else { return }
        isSaving = true
        message = ""
        Task {
            switch await files.choose(definition, for: example, of: word, as: name) {
            case .saved: onSaved(false)
            case .savedUnderAnotherWord: onSaved(true)
            case .failed(let reason): message = reason
            }
            isSaving = false
        }
    }
}

/// A sentence with the highlighted text slanted.
enum ExampleText {
    static func text(_ example: WordExample, size: CGFloat, textSize: DynamicTypeSize) -> Text {
        guard let range = example.emphasizedRange else { return Text(example.sentence) }
        let slanted = AppFont.slantedSerif(size: size, relativeTo: .body, textSize: textSize)
        return Text("\(Text(example.sentence[..<range.lowerBound]))\(Text(example.sentence[range]).font(slanted))\(Text(example.sentence[range.upperBound...]))")
    }
}
