import SwiftUI

/// One word, poster style: the lemma and metadata at the top, with a detail hint.
struct WordCardView: View {
    let word: Word
    var opensDetailOnLaunch = false
    var initialTab: WordDetailTab = .meanings
    @State private var isDetailPresented: Bool

    init(word: Word, opensDetailOnLaunch: Bool = false, initialTab: WordDetailTab = .meanings) {
        self.word = word
        self.opensDetailOnLaunch = opensDetailOnLaunch
        self.initialTab = initialTab
        _isDetailPresented = State(initialValue: opensDetailOnLaunch)
    }

    var body: some View {
        GeometryReader { screen in
            VStack(alignment: .leading, spacing: 0) {
                heading
                Spacer(minLength: 48)
                hint
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 48)
            .frame(maxWidth: .infinity, minHeight: screen.size.height, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture {
                isDetailPresented = true
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 24)
                    .onEnded { value in
                        guard value.translation.height < -50,
                              abs(value.translation.height) > abs(value.translation.width)
                        else { return }
                        isDetailPresented = true
                    }
            )
        }
        .foregroundStyle(Color.cardText)
        .background(Color.cardBackground)
        .sheet(isPresented: $isDetailPresented) {
            WordDetailView(word: word, initialTab: initialTab)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.cardBackground)
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(word.lemma)
                .font(AppFont.serif(size: 100, relativeTo: .largeTitle))
                .lineLimit(1)
                // Low enough for the longest word at the largest text size.
                .minimumScaleFactor(0.1)
                .accessibilityAddTraits(.isHeader)
            if let ipa = word.ipa {
                Text(ipa)
                    .font(.title3)
                    .foregroundStyle(Color.cardSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var hint: some View {
        VStack(alignment: .leading, spacing: 12) {
            if word.needsDecision {
                Text("Da decidere")
                    .font(.callout)
                    .foregroundStyle(Color.cardText)
            }
            Text(word.partOfSpeechLabel)
                .font(.callout)
                .foregroundStyle(Color.cardSecondaryText)
            Text(word.definition == nil && word.meanings.isEmpty ? "Tocca per i dettagli" : "Tocca per la definizione")
                .font(.callout)
                .foregroundStyle(Color.cardSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension Color {
    static let cardBackground = Color(red: 0x14 / 255, green: 0x21 / 255, blue: 0x1C / 255)
    static let cardText = Color(red: 0xF1 / 255, green: 0xEF / 255, blue: 0xE6 / 255)
    static let cardSecondaryText = Color(red: 0xA9 / 255, green: 0xBD / 255, blue: 0xB2 / 255)
}

#Preview("Word") {
    WordCardView(word: Word.samples[0])
}

#Preview("Long word") {
    WordCardView(word: Word.samples[Word.samples.count - 1])
}
