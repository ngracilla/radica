import SwiftUI

/// One word, poster style: the lemma at the top, its definition at the bottom.
struct WordCardView: View {
    let word: Word

    var body: some View {
        GeometryReader { screen in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    heading
                    Spacer(minLength: 48)
                    meaning
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 48)
                // At least a screen tall, so the two groups sit at its ends.
                .frame(maxWidth: .infinity, minHeight: screen.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(Color.cardText)
        .background(Color.cardBackground)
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

    private var meaning: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(word.partOfSpeechLabel)
                .font(.callout)
                .foregroundStyle(Color.cardSecondaryText)
            Text(word.definition)
                .font(AppFont.serif(size: 34, relativeTo: .largeTitle))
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
