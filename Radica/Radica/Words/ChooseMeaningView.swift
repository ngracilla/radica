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
    /// Whether the sentence goes to the typed word's card. Otherwise a word the dictionary does not have only takes its meaning.
    @State private var movesToTyped = false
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
                    // With a root there is always something to choose, so an empty group would only confuse.
                    if options.roots.isEmpty || !options.current.definitions.isEmpty { group(options.current) }
                    ForEach(options.roots) { group($0, keepsWord: true) }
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
    /// With `keepsWord` the definition is saved for the word that was read.
    private func group(_ group: MeaningOptions.Group, keepsWord: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            caption(Self.title(group.name))
            if group.definitions.isEmpty {
                Text("Il dizionario non ha una definizione. Puoi scriverla qui sotto.")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(group.definitions, id: \.self) { definition in
                Button { save(definition, as: keepsWord ? name : group.name, root: keepsWord ? group.name.lemma : nil) } label: {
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
            caption(isListed ? "La parola è sbagliata? Scrivi la forma del dizionario"
                    : "Non è nel dizionario? Scrivi la parola da cui deriva, e useremo i suoi significati")
            HStack(spacing: 12) {
                field(isListed ? "pentirsi" : "corpo", text: $typedForm)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit { Task { await search() } }
                Button("Cerca") { Task { await search() } }
                    .buttonStyle(.bordered)
                    .disabled(MarkdownText.oneLine(typedForm).isEmpty)
            }
            if !isListed, let other = typed.first?.name.lemma {
                VStack(alignment: .leading, spacing: 0) {
                    cardChoice("Resta su «\(name.lemma)»", moves: false)
                    cardChoice("Sposta su «\(other)»", moves: true)
                }
            }
            ForEach(typed) { group($0, keepsWord: keepsWord) }
        }
    }

    private var isListed: Bool { word.status == .found }
    private var keepsWord: Bool { !isListed && !movesToTyped }

    /// Which card the sentence will be on.
    private func cardChoice(_ title: String, moves: Bool) -> some View {
        Button {
            movesToTyped = moves
            ownName = moves ? typed.first?.name.key : nil
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: "checkmark").opacity(movesToTyped == moves ? 1 : 0).accessibilityHidden(true)
                Text(title).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            }
            .font(.callout)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(movesToTyped == moves ? .isSelected : [])
    }

    private func ownSection(_ options: MeaningOptions) -> some View {
        let names = ([options.current] + options.others + (keepsWord ? [] : typed)).map(\.name)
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
        let word = Word(id: "", lemma: name.lemma, partOfSpeech: PartOfSpeech(name.kind), genders: Gender.list(name.gender), definition: nil)
        return word.partOfSpeechLabel.isEmpty ? name.lemma : "\(name.lemma) · \(word.partOfSpeechLabel)"
    }

    private func search() async {
        typed = await files.options(typed: typedForm)
        movesToTyped = false
        ownName = keepsWord ? nil : typed.first?.name.key
    }

    private func save(_ definition: String, as name: WordName, root: String? = nil) {
        guard !isSaving else { return }
        isSaving = true
        message = ""
        Task {
            switch await files.choose(definition, for: example, of: word, as: name, root: root) {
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
