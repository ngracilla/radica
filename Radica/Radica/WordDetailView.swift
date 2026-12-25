import SwiftUI

enum WordDetailTab: String, CaseIterable, Hashable {
    case examples = "Esempi"
    case forms = "Forme"
    case wordsAndOrigin = "Parole e origine"
}

struct WordDetailView: View {
    let word: Word
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab: WordDetailTab

    init(word: Word, initialTab: WordDetailTab = .examples) {
        self.word = word
        _selectedTab = State(initialValue: Self.normalizedTab(initialTab, for: word))
    }

    private var availableTabs: [WordDetailTab] {
        Self.availableTabs(for: word)
    }

    static func normalizedTab(_ tab: WordDetailTab, for word: Word) -> WordDetailTab {
        availableTabs(for: word).contains(tab) ? tab : availableTabs(for: word).first ?? .examples
    }

    private static func availableTabs(for word: Word) -> [WordDetailTab] {
        WordDetailTab.allCases.filter { tab in
            switch tab {
            case .examples:
                !word.examples.isEmpty
            case .forms:
                !word.forms.isEmpty
            case .wordsAndOrigin:
                !word.synonyms.isEmpty || word.origin != nil
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    definition
                    if !word.otherSenses.isEmpty {
                        otherSenses
                    }
                    if !availableTabs.isEmpty {
                        tabBar
                        tabContent
                    }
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

    private var definition: some View {
        Text(word.definition)
            .font(AppFont.serif(size: 30, relativeTo: .title))
            .fixedSize(horizontal: false, vertical: true)
    }

    private var otherSenses: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Altri significati")
                .font(.callout)
                .foregroundStyle(Color.cardSecondaryText)
            ForEach(Array(word.otherSenses.enumerated()), id: \.offset) { index, sense in
                Text("\(index + 2). \(sense)")
                    .font(AppFont.serif(size: 21, relativeTo: .body))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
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
        case .examples:
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(word.examples.enumerated()), id: \.offset) { _, example in
                    emphasizedSentence(example)
                        .font(AppFont.serif(size: 24, relativeTo: .body))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        case .forms:
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(word.forms.enumerated()), id: \.offset) { _, form in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(form.label)
                            .font(.callout)
                            .foregroundStyle(Color.cardSecondaryText)
                        Text(form.value)
                            .font(AppFont.serif(size: 23, relativeTo: .body))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        case .wordsAndOrigin:
            VStack(alignment: .leading, spacing: 16) {
                if !word.synonyms.isEmpty {
                    Text(word.synonyms.joined(separator: ", "))
                        .font(AppFont.serif(size: 24, relativeTo: .body))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let origin = word.origin {
                    Text(origin)
                        .font(AppFont.serif(size: 24, relativeTo: .body))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func emphasizedSentence(_ example: WordExample) -> Text {
        guard let range = example.sentence.range(of: example.emphasizedText) else {
            return Text(example.sentence)
        }
        let prefix = String(example.sentence[..<range.lowerBound])
        let emphasized = String(example.sentence[range])
        let suffix = String(example.sentence[range.upperBound...])
        return Text(prefix) + Text(emphasized).italic() + Text(suffix)
    }
}

#Preview {
    WordDetailView(word: Word.samples[3], initialTab: .forms)
}
