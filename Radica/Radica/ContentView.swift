//
//  ContentView.swift
//  Radica
//
//  Created by Nick Gracilla on 2026-12-20.
//

import SwiftUI

/// The word cards, one per screen, swiped left and right.
struct ContentView: View {
    private let words = Word.samples
    @State private var position = ScrollPosition(idType: Word.ID.self)
    private let startID: Word.ID?
    private let opensDetailOnLaunch: Bool
    private let initialTab: WordDetailTab

    init() {
        #if DEBUG
        // `-startWord <id>` on launch, for screenshots: simctl cannot swipe.
        let requested = UserDefaults.standard.string(forKey: "startWord")
        let openDetail = UserDefaults.standard.bool(forKey: "openDetail")
        let tab = UserDefaults.standard.string(forKey: "tab")
        #else
        let requested: String? = nil
        let openDetail = false
        let tab: String? = nil
        #endif
        startID = Self.startID(requested: requested, in: Word.samples)
        opensDetailOnLaunch = openDetail
        initialTab = WordDetailTab(rawValue: tab ?? "") ?? .examples
    }

    /// The requested word if there is one, otherwise the first.
    nonisolated static func startID(requested: String?, in words: [Word]) -> Word.ID? {
        words.first { $0.id == requested }?.id ?? words.first?.id
    }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(words) { word in
                    WordCardView(
                        word: word,
                        opensDetailOnLaunch: opensDetailOnLaunch && word.id == startID,
                        initialTab: initialTab
                    )
                        .containerRelativeFrame([.horizontal, .vertical])
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByOne))
        .scrollPosition($position)
        // An initial position is ignored before the cards have a size.
        .task {
            if let startID { position.scrollTo(id: startID) }
        }
        .scrollIndicators(.hidden)
        .background(Color.cardBackground.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
