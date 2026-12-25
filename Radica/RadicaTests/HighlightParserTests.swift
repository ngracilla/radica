import Testing
@testable import Radica

struct HighlightParserTests {
    private func found(_ note: String) -> [String] {
        HighlightParser.highlights(in: note).map(\.text)
    }

    // MARK: Highlights are found

    @Test func findsOneWord() {
        #expect(found("Il lavoro non ha bisogno di particolari ==accortezze== ed è finito.") == ["accortezze"])
    }

    @Test func findsAnExpressionAsOneHighlight() {
        #expect(found("Ha comprato la casa ==a scatola chiusa== senza vederla.") == ["a scatola chiusa"])
    }

    @Test func findsSeveralInOneParagraphWithTheSameParagraph() {
        let highlights = HighlightParser.highlights(in: "La ==nebbia== era fitta e il ==crepuscolo== lento.")
        #expect(highlights.map(\.text) == ["nebbia", "crepuscolo"])
        #expect(Set(highlights.map(\.paragraph)).count == 1)
    }

    @Test func findsHighlightsInSeveralParagraphs() {
        #expect(found("Prima ==uno==.\n\nPoi ==due==.") == ["uno", "due"])
    }

    @Test func ignoresAnEmptyOrUnmatchedMarker() {
        #expect(found("Niente ==== qui.").isEmpty)
        #expect(found("Solo un == marcatore aperto.").isEmpty)
        #expect(found("Aperto ==senza chiusura").isEmpty)
    }

    @Test func ignoresComparisonsAndEqualsSigns() {
        #expect(found("Se a == b allora c == d.").isEmpty)
        #expect(found("a === b").isEmpty)
    }

    @Test func readsCrlfNotes() {
        #expect(found("---\r\ntitle: x\r\n---\r\nLa ==nebbia== qui.\r\n") == ["nebbia"])
    }

    // MARK: Code, math and frontmatter are ignored

    @Test func ignoresFrontmatter() {
        #expect(found("---\ntitle: \"==non== un evidenziato\"\n---\nTesto con ==parola==.") == ["parola"])
    }

    @Test func ignoresFencedCode() {
        #expect(found("Prima ==uno==.\n\n```\nlet x = ==due==\n```\n\nDopo ==tre==.") == ["uno", "tre"])
        #expect(found("~~~\n==in codice==\n~~~") .isEmpty)
    }

    @Test func ignoresInlineCode() {
        #expect(found("Scrivi `a == b` e ==poi== basta.") == ["poi"])
        #expect(found("Scrivi `==x==` soltanto.").isEmpty)
    }

    @Test func ignoresMath() {
        #expect(found("$$\na ==b== c\n$$\nPoi ==ciao==.") == ["ciao"])
        #expect(found("Vale $x ==y== z$ e ==ciao==.") == ["ciao"])
    }

    @Test func doesNotTreatEqualsInAnAddressAsAHighlight() {
        let text = "Vedi [l'articolo](https://esempio.it/p?id=abc==&x=1) e ==parola== qui."
        #expect(found(text) == ["parola"])
        #expect(found("Guarda https://esempio.it/?q=a==b e ==parola==.") == ["parola"])
    }

    // MARK: Blocks

    @Test func keepsTheKindOfBlock() {
        let note = """
        # Titolo con ==titolo==

        Paragrafo con ==paragrafo==.

        - elemento con ==elenco==
        - altro ==secondo==

        > citazione ==citata==

        | a | ==cella== |
        | - | - |
        """
        let highlights = HighlightParser.highlights(in: note)
        #expect(highlights.map(\.text) == ["titolo", "paragrafo", "elenco", "secondo", "citata", "cella"])
        #expect(highlights.map(\.blockKind) == [.heading, .paragraph, .listItem, .listItem, .quote, .tableRow])
    }

    @Test func eachListItemIsItsOwnBlock() {
        let highlights = HighlightParser.highlights(in: "- primo ==uno==\n- secondo ==due==")
        #expect(highlights.map(\.paragraph) == ["primo uno", "secondo due"])
    }

    @Test func aWrappedParagraphIsOneBlock() {
        let highlights = HighlightParser.highlights(in: "La prima riga\ncontinua ==qui== davvero.")
        #expect(highlights.first?.paragraph == "La prima riga continua qui davvero.")
    }

    // MARK: Context

    @Test func theSentenceIsOnlyTheSentenceWithTheHighlight() {
        let note = "Era tardi. La ==nebbia== copriva la valle. Nessuno parlava."
        let highlight = HighlightParser.highlights(in: note).first
        #expect(highlight?.sentence == "La ==nebbia== copriva la valle.")
        #expect(highlight?.paragraph == "Era tardi. La nebbia copriva la valle. Nessuno parlava.")
    }

    @Test func titlesDoNotEndASentence() {
        let note = "Ieri il sig. Rossi ha incontrato la dott. Bianchi e il ==crepuscolo== era vicino."
        #expect(HighlightParser.highlights(in: note).first?.sentence ==
                "Ieri il sig. Rossi ha incontrato la dott. Bianchi e il ==crepuscolo== era vicino.")
    }

    @Test func linksBoldAndImagesBecomeReadableText() {
        let note = "Leggi [questa **guida**](https://esempio.it/x) con ==nebbia== e ![foto](a.png) [[Altra nota|un'altra]]."
        let highlight = HighlightParser.highlights(in: note).first
        #expect(highlight?.sentence == "Leggi questa guida con ==nebbia== e un'altra.")
        #expect(highlight?.plainSentence == "Leggi questa guida con nebbia e un'altra.")
    }

    @Test func aHighlightInsideALinkOrBoldKeepsOnlyItsWords() {
        #expect(found("Vedi [==nebbia==](https://esempio.it) qui.") == ["nebbia"])
        #expect(found("Vedi ==[nebbia](https://esempio.it)== qui.") == ["nebbia"])
        #expect(found("Era **==fitta==** davvero.") == ["fitta"])
        #expect(found("Era ==**fitta**== davvero.") == ["fitta"])
    }

    @Test func footnoteMarksAndHtmlAreRemoved() {
        let note = "La ==nebbia==[^1] era <b>fitta</b>."
        #expect(HighlightParser.highlights(in: note).first?.sentence == "La ==nebbia== era fitta.")
    }

    @Test func theSentenceMarksTheHighlightThatWasMeantNotAnEarlierSameWord() {
        let highlight = HighlightParser.highlights(in: "La nebbia copriva la ==nebbia==.").first
        #expect(highlight?.sentence == "La nebbia copriva la ==nebbia==.")
    }

    @Test func aCodeLineThatStartsWithTheFenceDoesNotEndTheBlock() {
        let note = "```\n```swift\nlet a = ==x==\n```\nPoi ==parola== qui."
        #expect(found(note) == ["parola"])
    }

    @Test func aLongerClosingFenceEndsTheBlock() {
        #expect(found("````\n==dentro==\n`````\nFuori ==parola==.") == ["parola"])
    }

    @Test func aNoteWithoutHighlightsHasNone() {
        #expect(found("Niente evidenziato qui.\n\nNeanche qui.").isEmpty)
    }

    @Test func aRepeatedHighlightKeepsItsOwnPlaceInTheSentence() throws {
        let found = HighlightParser.highlights(in: "Ciao. La ==porta== che lui ==porta== è pesante.")
        #expect(found.map(\.occurrenceInSentence) == [1, 2])
        let places = try found.map { highlight in
            let place = try #require(highlight.plainSentenceAndRange)
            return place.sentence.distance(from: place.sentence.startIndex, to: place.range.lowerBound)
        }
        #expect(places == [3, 17])
    }
}
