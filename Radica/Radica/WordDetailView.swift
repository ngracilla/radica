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
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var selectedTab: WordDetailTab
    @State private var showsOtherSenses = false
    @State private var showsAllForms: Bool
    @State private var message = ""

    init(word: Word, initialTab: WordDetailTab = .meanings) {
        self.word = word
        _selectedTab = State(initialValue: Self.normalizedTab(initialTab, for: word))
        #if DEBUG
        // `-allForms YES` on launch, for screenshots.
        _showsAllForms = State(initialValue: UserDefaults.standard.bool(forKey: "allForms"))
        #else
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
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(word.lemma)
                .font(AppFont.serif(size: 52, relativeTo: .largeTitle))
                .fixedSize(horizontal: false, vertical: true)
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
            if word.definition == nil {
                Text(word.status == .unconfirmed ? "Il dizionario non ha questa espressione."
                     : word.status == .notFound ? "Il dizionario non ha questa parola."
                     : "Il dizionario non ha una definizione.")
                    .font(.callout)
                    .foregroundStyle(Color.cardSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !word.examples.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    caption("Le tue frasi")
                    ForEach(Array(word.examples.enumerated()), id: \.offset) { _, example in
                        sentence(example)
                    }
                    if !message.isEmpty {
                        caption(message)
                    }
                }
            }
            if let definition = word.definition {
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    caption("Senso 1")
                    Text(definition)
                        .font(AppFont.serif(size: 27, relativeTo: .title))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !word.otherSenses.isEmpty {
                otherSenses
            }
        }
    }

    private func sentence(_ example: WordExample) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            emphasizedSentence(example)
                .font(AppFont.serif(size: 22, relativeTo: .body))
                .fixedSize(horizontal: false, vertical: true)
            if let path = example.notePath {
                Button("Apri la fonte ›") { open(path, blockID: example.blockID) }
                    .font(.callout)
                    .foregroundStyle(Color.cardSecondaryText)
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
            }
        }
    }

    private var otherSenses: some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()
            Button {
                showsOtherSenses.toggle()
            } label: {
                HStack {
                    Text("Altri significati (\(word.otherSenses.count))")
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
                ForEach(Array(word.otherSenses.enumerated()), id: \.offset) { index, sense in
                    Text("\(index + 2). \(sense)")
                        .font(AppFont.serif(size: 21, relativeTo: .body))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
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
            if word.partOfSpeech == .verb {
                verbForms
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(Array(FormTables.nominalForms(word.forms, headword: word.lemma, partOfSpeech: word.partOfSpeech, gender: word.gender).enumerated()), id: \.offset) { _, table in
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

    private func emphasizedSentence(_ example: WordExample) -> Text {
        guard let range = example.emphasizedRange else {
            return Text(example.sentence)
        }
        let prefix = String(example.sentence[..<range.lowerBound])
        let emphasized = String(example.sentence[range])
        let suffix = String(example.sentence[range.upperBound...])
        let slanted = AppFont.slantedSerif(size: 22, relativeTo: .body, textSize: textSize)
        return Text("\(Text(prefix))\(Text(emphasized).font(slanted))\(Text(suffix))")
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
