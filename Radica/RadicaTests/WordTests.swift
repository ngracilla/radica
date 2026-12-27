import Testing
import UIKit
@testable import Radica

struct WordTests {
    private let words = Word.samples

    @Test func sampleIDsAreUnique() {
        #expect(Set(words.map(\.id)).count == words.count)
    }

    @Test func samplesCoverTheCardCases() {
        #expect((5...10).contains(words.count))
        #expect(words.contains { $0.gender == .masculine && $0.partOfSpeech == .noun })
        #expect(words.contains { $0.gender == .feminine && $0.partOfSpeech == .noun })
        #expect(words.contains { $0.partOfSpeech == .verb })
        #expect(words.contains { $0.partOfSpeech == .adjective })
        #expect(words.contains { $0.lemma.count >= 20 })
        #expect(words.contains { $0.ipa == nil })
    }

    @Test func everyNounHasAGender() {
        #expect(words.filter { $0.partOfSpeech == .noun }.allSatisfy { $0.gender != nil })
    }

    @Test func everySampleHasDefinitionAndExamples() {
        #expect(words.allSatisfy { $0.definition?.isEmpty == false && !$0.examples.isEmpty })
    }

    @Test func everyExampleEmphasizesTextInItsSentence() {
        #expect(words.flatMap(\.examples).allSatisfy {
            !$0.emphasizedText.isEmpty && $0.sentence.contains($0.emphasizedText)
        })
    }

    @Test func adverbsHaveNoForms() {
        #expect(words.filter { $0.partOfSpeech == .adverb }.allSatisfy { $0.forms.isEmpty })
    }

    @Test func detailTabFallsBackWhenRequestedTabIsUnavailable() {
        #expect(WordDetailView.normalizedTab(.forms, for: words.first { $0.partOfSpeech == .adverb }!) == .meanings)
        #expect(WordDetailView.normalizedTab(.forms, for: words.first { $0.partOfSpeech == .verb }!) == .forms)
    }

    @Test(arguments: [
        (PartOfSpeech.noun, Gender.masculine as Gender?, "s.m."),
        (.noun, .feminine, "s.f."),
        (.verb, nil, "v."),
        (.adjective, nil, "agg."),
        (.adverb, nil, "avv."),
    ])
    func partOfSpeechLabel(partOfSpeech: PartOfSpeech, gender: Gender?, label: String) {
        let word = Word(id: "x", lemma: "x", partOfSpeech: partOfSpeech, genders: gender.map { [$0] } ?? [], definition: "x")
        #expect(word.partOfSpeechLabel == label)
    }

    @Test(arguments: [
        ("feminine" as String?, [Gender.feminine], "s.f."),
        ("masculine,feminine", [.masculine, .feminine], "s."),
        (nil, [], "s."),
    ])
    func aNounKeepsEveryGender(value: String?, genders: [Gender], label: String) {
        let word = Word(id: "x", lemma: "x", partOfSpeech: .noun, genders: Gender.list(value), definition: "x")
        #expect(word.genders == genders)
        #expect(word.partOfSpeechLabel == label)
    }

    @Test func startsOnTheRequestedWordOrTheFirst() {
        #expect(ContentView.startID(requested: words[2].id, in: words) == words[2].id)
        #expect(ContentView.startID(requested: "missing", in: words) == words[0].id)
        #expect(ContentView.startID(requested: nil, in: words) == words[0].id)
    }

    @Test func bundledSerifLoadsByName() {
        #expect(AppFont.isRegistered)
        #expect(UIFont(name: AppFont.serifName, size: 20)?.fontName == AppFont.serifName)
    }
}
