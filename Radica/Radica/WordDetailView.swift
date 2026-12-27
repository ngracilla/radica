import SwiftUI

enum WordDetailTab: String, CaseIterable, Hashable {
    case meanings = "Significati"
    case forms = "Forme"
    case origin = "Origine"
}

struct WordDetailView: View {
    let word: Word
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.vaultName) private var vaultName
    /// Nil in previews, where nothing can be saved.
    @Environment(WordFilesModel.self) private var files: WordFilesModel?
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var selectedTab: WordDetailTab
    @State private var showsOtherSenses: Bool
    @State private var showsAllForms: Bool
    @State private var message = ""
    @State private var sentenceToDecide: WordExample?

    init(word: Word, initialTab: WordDetailTab = .meanings) {
        self.word = word
        _selectedTab = State(initialValue: Self.normalizedTab(initialTab, for: word))
        #if DEBUG
        // `-allForms YES` and `-otherSenses YES` on launch, for screenshots.
        _showsAllForms = State(initialValue: UserDefaults.standard.bool(forKey: "allForms"))
        _showsOtherSenses = State(initialValue: UserDefaults.standard.bool(forKey: "otherSenses"))
        #else
        _showsOtherSenses = State(initialValue: false)
        _showsAllForms = State(initialValue: false)
        #endif
    }

    private var availableTabs: [WordDetailTab] {
        Self.availableTabs(for: word)
    }

    static func normalizedTab(_ tab: WordDetailTab, for word: Word) -> WordDetailTab {
        availableTabs(for: word).contains(tab) ? tab : availableTabs(for: word).first ?? .meanings
    }

    private static func availableTabs(for word: Word) -> [WordDetailTab] {
        WordDetailTab.allCases.filter { tab in
            switch tab {
            case .meanings:
                true
            case .forms:
                !word.forms.isEmpty
            case .origin:
                word.origin != nil
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    tabBar
                    tabContent
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .foregroundStyle(Color.cardText)
            .background(Color.cardBackground)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") {
                        dismiss()
                    }
                    .foregroundStyle(Color.cardText)
                }
            }
            .preferredColorScheme(.dark)
            .navigationDestination(isPresented: $showsAllForms) { allForms }
            .navigationDestination(item: $sentenceToDecide) { example in
                if let name = word.name {
                    ChooseMeaningView(word: word, name: name, example: example) { isOnAnotherCard in
                        if isOnAnotherCard { dismiss() } else { sentenceToDecide = nil }
                    }
                }
            }
            #if DEBUG
            // `-choose YES` on launch, for screenshots.
            .task {
                if UserDefaults.standard.bool(forKey: "choose") {
                    sentenceToDecide = word.examples.first ?? word.meanings.first?.sentences.first
                }
            }
            #endif
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(word.lemma)
                .font(AppFont.serif(size: 52, relativeTo: .largeTitle))
                .fixedSize(horizontal: false, vertical: true)
            if let root = word.root {
                Text("da \(Text(root).italic())")
                    .font(.callout)
                    .foregroundStyle(Color.cardSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 12) {
                if let ipa = word.ipa {
                    Text(ipa)
                }
                Text(word.partOfSpeechLabel)
            }
            .font(.callout)
            .foregroundStyle(Color.cardSecondaryText)
        }
    }

    private var meanings: some View {
        VStack(alignment: .leading, spacing: 20) {
            if word.meanings.isEmpty { noDefinition }
            if !message.isEmpty {
                Text(message).font(.callout).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(word.meanings.enumerated()), id: \.offset) { index, meaning in
                if index > 0 { Divider() }
                VStack(alignment: .leading, spacing: 8) {
                    caption("Senso \(index + 1)")
                    Text(meaning.definition)
                        .font(AppFont.serif(size: 27, relativeTo: .title))
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(Array(meaning.sentences.enumerated()), id: \.offset) { _, example in
                    sentence(example)
                }
            }
            if !word.examples.isEmpty {
                if !word.meanings.isEmpty { Divider() }
                VStack(alignment: .leading, spacing: 12) {
                    caption(word.needsDecision ? "Da decidere" : "Le tue frasi")
                    ForEach(Array(word.examples.enumerated()), id: \.offset) { _, example in
                        sentence(example)
                    }
                }
            }
            if !word.meanings.isEmpty { noDefinition }
            if !word.unchosenDefinitions.isEmpty { dictionaryDefinitions }
        }
    }

    @ViewBuilder
    private var noDefinition: some View {
        if word.definition == nil || word.status != .found {
            Text(word.status == .unconfirmed ? "Il dizionario non ha questa espressione."
                 : word.status == .notFound ? "Il dizionario non ha questa parola."
                 : "Il dizionario non ha una definizione.")
                .font(.callout)
                .foregroundStyle(Color.cardSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func sentence(_ example: WordExample) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ExampleText.text(example, size: 22, textSize: textSize)
                .font(AppFont.serif(size: 22, relativeTo: .body))
                .fixedSize(horizontal: false, vertical: true)
            if word.name != nil, files != nil {
                if example.saved == nil {
                    // The main thing to do here, so it stands out from the links.
                    Button { choose(example) } label: {
                        Text("Scegli il significato")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Color.cardBackground)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .frame(minHeight: 44)
                            .background(Color.cardText, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 12)
                } else {
                    Button("Cambia significato ›") { choose(example) }
                        .font(.callout)
                        .buttonStyle(.plain)
                        .frame(minHeight: 44)
                }
            }
            if let path = example.notePath {
                Button("Apri la fonte ›") { open(path, blockID: example.blockID) }
                    .font(.callout)
                    .foregroundStyle(Color.cardSecondaryText)
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
            }
        }
    }

    private func choose(_ example: WordExample) {
        Task {
            message = await files?.checkReady() ?? ""
            if message.isEmpty { sentenceToDecide = example }
        }
    }

    /// The dictionary's definitions that are not chosen: the first one open only while nothing is chosen.
    private var dictionaryDefinitions: some View {
        let definitions = word.numberedDefinitions
        let first = word.meanings.isEmpty ? definitions.first : nil
        let folded = first == nil ? definitions : Array(definitions.dropFirst())
        let title = word.status == .found ? "Dal dizionario" : ["Dal dizionario", word.root].compactMap { $0 }.joined(separator: ": ")
        return VStack(alignment: .leading, spacing: 12) {
            Divider()
            if let first {
                caption(title)
                definitionList([first], font: AppFont.serif(size: 27, relativeTo: .title))
            }
            if !folded.isEmpty {
                Button {
                    showsOtherSenses.toggle()
                } label: {
                    HStack {
                        Text(first == nil ? "\(title) (\(folded.count))" : "Altri significati (\(folded.count))")
                        Spacer()
                        Image(systemName: showsOtherSenses ? "chevron.down" : "chevron.right")
                            .accessibilityHidden(true)
                    }
                    .font(.callout)
                    .foregroundStyle(Color.cardSecondaryText)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(showsOtherSenses ? "Aperto" : "Chiuso")
                if showsOtherSenses {
                    definitionList(folded, font: AppFont.serif(size: 21, relativeTo: .body))
                }
            }
        }
    }

    /// Definitions with their numbers in a column, so that every line of a long one stays beside its number.
    private func definitionList(_ definitions: [NumberedDefinition], font: Font) -> some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 12) {
            ForEach(Array(definitions.enumerated()), id: \.offset) { _, definition in
                GridRow {
                    if let number = definition.number {
                        Text("\(number).").foregroundStyle(Color.cardSecondaryText).fixedSize()
                    }
                    Text(definition.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .font(font)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(Color.cardSecondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func open(_ path: String, blockID: String?) {
        guard let vaultName, let url = ObsidianLink.url(vault: vaultName, notePath: path, blockID: blockID) else {
            message = "Non è possibile aprire la fonte."
            return
        }
        openURL(url) { accepted in
            message = accepted ? "" : "Non è possibile aprire Obsidian."
        }
    }

    private var verbForms: some View {
        VStack(alignment: .leading, spacing: 20) {
            if let auxiliary = word.auxiliary {
                caption("Ausiliare: \(auxiliary.replacingOccurrences(of: ",", with: " / "))")
            }
            ForEach(Array(FormTables.chosenVerbForms(word.forms).enumerated()), id: \.offset) { _, table in
                FormTableView(table: table)
            }
            Divider()
            Button {
                showsAllForms = true
            } label: {
                HStack {
                    Text("Tutte le forme")
                    Spacer()
                    Image(systemName: "chevron.right").accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var allForms: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                if let auxiliary = word.auxiliary {
                    caption("Tutte le forme · ausiliare: \(auxiliary.replacingOccurrences(of: ",", with: " / "))")
                }
                ForEach(Array(FormTables.allVerbForms(word.forms).enumerated()), id: \.offset) { _, table in
                    FormTableView(table: table)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .foregroundStyle(Color.cardText)
        .background(Color.cardBackground)
    }

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 24) {
                ForEach(availableTabs, id: \.self) { tab in
                    Button {
                        selectedTab = tab
                    } label: {
                        VStack(spacing: 8) {
                            Text(tab.rawValue)
                                .multilineTextAlignment(.leading)
                                .foregroundStyle(selectedTab == tab ? Color.cardText : Color.cardSecondaryText)
                            Rectangle()
                                .fill(selectedTab == tab ? Color.cardText : .clear)
                                .frame(height: 2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .meanings:
            meanings
        case .forms:
            switch word.partOfSpeech {
            case .verb:
                verbForms
            case .noun:
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(NounForms.lines(word.forms, headword: word.lemma, genders: word.genders).enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(AppFont.serif(size: 23, relativeTo: .body))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            default:
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(Array(FormTables.adjectiveForms(word.forms, headword: word.lemma).enumerated()), id: \.offset) { _, table in
                        FormTableView(table: table)
                    }
                }
            }
        case .origin:
            if let origin = word.origin {
                Text(origin)
                    .font(AppFont.serif(size: 24, relativeTo: .body))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// A table of forms; when it is too wide, as at large text sizes, each column is listed on its own.
private struct FormTableView: View {
    let table: FormTable

    var body: some View {
        ViewThatFits(in: .horizontal) {
            grid
            list
        }
    }

    private var grid: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 20, verticalSpacing: 10) {
            GridRow {
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                ForEach(table.columns, id: \.self) { label($0) }
            }
            ForEach(Array(table.rows.enumerated()), id: \.offset) { _, row in
                Divider()
                GridRow {
                    label(row.label)
                    ForEach(Array(row.values.enumerated()), id: \.offset) { _, value in
                        form(value).fixedSize()
                    }
                }
            }
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(table.columns.enumerated()), id: \.offset) { index, column in
                label(column)
                ForEach(Array(table.rows.enumerated()), id: \.offset) { _, row in
                    VStack(alignment: .leading, spacing: 2) {
                        label(row.label)
                        form(row.values[index])
                    }
                }
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(Color.cardSecondaryText)
    }

    private func form(_ text: String) -> some View {
        Text(text).font(AppFont.serif(size: 23, relativeTo: .body))
    }
}

#Preview {
    WordDetailView(word: Word.samples[3], initialTab: .forms)
}
