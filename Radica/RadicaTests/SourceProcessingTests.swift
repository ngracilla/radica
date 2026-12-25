import Foundation
import Testing
@testable import Radica

private func ids() -> () -> String {
    var count = 0
    return { count += 1; return "id\(count)" }
}

private func process(_ text: String, renew: Bool = false) -> String {
    SourceProcessing.process(
        text, now: Date(timeIntervalSince1970: 1_800_000_000), renewSourceID: renew,
        makeBlockID: ids(), makeSourceID: { "note-id" })
}

private let clipped = """
---
title: "Una pagina"
tags:
  - "clippings"
---
Un piatto ==da riscoprire== oggi.

Nessuna parola qui.

- elemento con ==parola== dentro

Un altro ==passaggio== e un'altra ==cosa==.
"""

struct SourceProcessingTests {
    @Test func aNewlyClippedNoteGainsPropertiesAndBlockIdsOnPlainParagraphsOnly() {
        let result = process(clipped)
        #expect(SourceProcessing.property("radica_source_id", in: result) == "note-id")
        #expect(SourceProcessing.property("radica_processed", in: result) != nil)
        #expect(result.contains("Un piatto ==da riscoprire== oggi. ^id1\n"))
        #expect(result.contains("Un altro ==passaggio== e un'altra ==cosa==. ^id2"))
        #expect(result.contains("Nessuna parola qui.\n"))
        #expect(result.contains("- elemento con ==parola== dentro\n"))
        #expect(!result.contains("dentro ^"))
        // The rest of the note is as it was.
        let withoutAdditions = result
            .replacingOccurrences(of: " ^id1", with: "").replacingOccurrences(of: " ^id2", with: "")
            .components(separatedBy: "\n").filter { !$0.hasPrefix("radica_") }.joined(separator: "\n")
        #expect(withoutAdditions == clipped)
    }

    @Test func aHighlightAddedLaterGainsOnlyItsParagraphAnId() {
        let first = process(clipped)
        let edited = first.replacingOccurrences(of: "Nessuna parola qui.", with: "Nessuna ==parola== qui.")
        let result = SourceProcessing.process(
            edited, now: Date(timeIntervalSince1970: 1_800_000_500), makeBlockID: { "later1" },
            makeSourceID: { "other" })
        #expect(result.contains("Nessuna ==parola== qui. ^later1"))
        #expect(result.contains("oggi. ^id1\n"))
        #expect(SourceProcessing.property("radica_source_id", in: result) == "note-id")
        #expect(SourceProcessing.property("radica_processed", in: result) != SourceProcessing.property("radica_processed", in: first))
    }

    @Test func aHighlightInAParagraphThatHasAnIdLeavesTheNoteAlone() {
        let first = process(clipped)
        let edited = first.replacingOccurrences(of: "da riscoprire==", with: "da riscoprire== e ==molto==")
        #expect(process(edited) == edited)
    }

    @Test func anIdWrittenByTheUserIsUsed() {
        let note = "---\ntitle: x\n---\nUna ==parola== qui. ^mio-id\n"
        let result = process(note)
        #expect(result.contains("qui. ^mio-id\n"))
        #expect(!result.contains("^id1"))
        #expect(SourceProcessing.property("radica_source_id", in: result) == "note-id")
    }

    @Test func aNoteWithoutHighlightsIsNotChanged() {
        let note = "---\ntitle: x\n---\nNessuna evidenza qui.\n"
        #expect(process(note) == note)
    }

    @Test func aNoteWhoseOnlyHighlightIsInAListIsNotChanged() {
        let note = "---\ntitle: x\n---\n- elemento ==parola==\n> citazione ==altra==\n"
        #expect(process(note) == note)
    }

    @Test func processingAProcessedNoteChangesNothing() {
        let once = process(clipped)
        #expect(process(once) == once)
    }

    @Test func newIdsAvoidThoseAlreadyInTheNote() {
        let note = "Una ==parola== qui.\n\nAltro testo ^aaaaaa\n"
        var queue = ["aaaaaa", "bbbbbb"]
        let result = SourceProcessing.process(
            note, makeBlockID: { queue.removeFirst() }, makeSourceID: { "n" })
        #expect(result.contains("Una ==parola== qui. ^bbbbbb"))
    }

    @Test func aWrappedParagraphGetsItsIdOnTheLastLine() {
        let note = "Prima riga con ==parola==\nseconda riga.\n"
        let result = process(note)
        #expect(result.contains("Prima riga con ==parola==\nseconda riga. ^id1\n"))
    }

    @Test func windowsLineEndingsAreKept() {
        let note = "---\r\ntitle: x\r\n---\r\nUna ==parola== qui.\r\n\r\nFine.\r\n"
        let result = process(note)
        #expect(result.contains("qui. ^id1\r\n"))
        #expect(!result.replacingOccurrences(of: "\r\n", with: "").contains("\n"))
        #expect(!result.replacingOccurrences(of: "\r\n", with: "").contains("\r"))
    }

    @Test func aNoteWithoutFrontmatterGainsAFrontmatterBlock() {
        let result = process("Una ==parola== qui.\n")
        #expect(result.hasPrefix("---\nradica_source_id: note-id\nradica_processed: "))
        #expect(result.contains("qui. ^id1"))
    }

    @Test func trailingWhitespaceIsKept() {
        let note = "Una ==parola== qui.  \n\nFine.\n"
        #expect(process(note).contains("qui.  ^id1\n"))
        let tab = "Una ==parola== qui.\t\n\nFine.\n"
        #expect(process(tab).contains("qui.\t^id1\n"))
    }

    @Test func frontmatterClosedWithThreeDotsGainsItsPropertiesInThatBlock() {
        let note = "---\ntitle: x\n...\nUna ==parola== qui.\n"
        let result = process(note)
        #expect(result.hasPrefix("---\ntitle: x\nradica_source_id: note-id\nradica_processed: "))
        #expect(result.contains("\n...\nUna ==parola== qui. ^id1\n"))
        #expect(result.components(separatedBy: "---").count == 2)
    }

    @Test func renewingGivesANewSourceId() {
        let first = process(clipped)
        let renewed = SourceProcessing.process(
            first, now: Date(timeIntervalSince1970: 1_800_000_900), renewSourceID: true,
            makeBlockID: ids(), makeSourceID: { "fresh" })
        #expect(SourceProcessing.property("radica_source_id", in: renewed) == "fresh")
        #expect(renewed.contains("oggi. ^id1\n"))
    }

    @Test func timestampsKeepTheDateAndTime() {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(SourceProcessing.date(from: SourceProcessing.timestamp(date)) == date)
    }
}

struct OldSourceIDNameTests {
    private let old = "---\nradica_id: n\n---\nUna ==parola== qui. ^k1\n"
    private var new: String { old.replacingOccurrences(of: "radica_id", with: "radica_source_id") }

    private func identities(_ note: String) -> [HighlightIdentity] {
        let id = SourceProcessing.sourceID(in: note)
        return HighlightParser.highlights(in: note).compactMap { $0.identity(noteID: id) }
    }

    @Test func aNoteNotYetRenamedCountsAsProcessedWithItsId() {
        #expect(SourceProcessing.sourceID(in: old) == "n")
    }

    @Test func theNewNameWinsWhenBothArePresent() {
        let both = "---\nradica_id: old\nradica_source_id: new\n---\nUna ==parola== qui. ^k1\n"
        #expect(SourceProcessing.sourceID(in: both) == "new")
        #expect(process(both) == both)
    }

    @Test func identitiesAreTheSameBeforeAndAfterTheRename() {
        #expect(process(old) == new)
        #expect(identities(old) == identities(process(old)))
        #expect(identities(old).count == 1)
    }

    @Test func onlyTheNameChangesAndTheProcessedTimeStays() {
        let note = "---\ntitle: x\nradica_id: \"n\"\nradica_processed: 2026-12-21T10:00:00+01:00\n---\nUna ==parola== qui. ^k1\n"
        #expect(SourceProcessing.needsProcessing(HighlightParser.analyze(note), in: note))
        #expect(process(note) == note.replacingOccurrences(of: "radica_id", with: "radica_source_id"))
    }

    @Test func aNoteWhoseHighlightsWereRemovedIsRenamed() {
        let note = "---\nradica_id: n\n---\nNiente qui.\n"
        #expect(process(note) == "---\nradica_source_id: n\n---\nNiente qui.\n")
    }

    @Test func windowsLineEndingsAreKeptByTheRename() {
        let note = "---\r\nradica_id: n\r\n---\r\nNiente qui.\r\n"
        #expect(process(note) == "---\r\nradica_source_id: n\r\n---\r\nNiente qui.\r\n")
    }

    @Test func theNameInTheBodyIsLeftAlone() {
        let note = "---\ntitle: x\n---\nradica_id: n\n"
        #expect(process(note) == note)
    }

    @Test func aRenamedNoteThatAlsoNeedsABlockIdKeepsItsId() {
        let result = process("---\nradica_id: n\n---\nUna ==parola== qui.\n")
        #expect(SourceProcessing.property("radica_source_id", in: result) == "n")
        #expect(SourceProcessing.property("radica_id", in: result) == nil)
        #expect(result.contains("qui. ^id1"))
    }
}

struct HighlightIdentityTests {
    private func identities(_ note: String) -> [HighlightIdentity] {
        let id = SourceProcessing.property("radica_source_id", in: note)
        return HighlightParser.highlights(in: note).compactMap { $0.identity(noteID: id) }
    }

    @Test func twoHighlightsInOneParagraphShareABlockIdButHaveDifferentIdentities() {
        let note = "---\nradica_source_id: n\n---\nLa ==nebbia== e il ==vento== ^k1\n"
        let found = identities(note)
        #expect(found.count == 2)
        #expect(Set(found.map(\.blockID)) == ["k1"])
        #expect(Set(found).count == 2)
    }

    @Test func theSameTextTwiceInAParagraphIsToldApartByOccurrence() {
        let note = "---\nradica_source_id: n\n---\nLa ==nebbia== copriva la ==nebbia==. ^k1\n"
        #expect(identities(note).map(\.occurrence) == [1, 2])
    }

    @Test func textAddedBeforeAHighlightKeepsItsIdentity() {
        let before = "---\nradica_source_id: n\n---\nLa ==nebbia== era fitta. ^k1\n"
        let after = "---\nradica_source_id: n\n---\nQuella mattina la ==nebbia== era fitta. ^k1\n"
        #expect(identities(before) == identities(after))
    }

    @Test func theIdentityDoesNotDependOnTheFileName() {
        // Identity is made only of the note's radica_source_id, the block id, the text and the occurrence.
        let note = "---\nradica_source_id: n\n---\nUna ==parola== qui. ^k1\n"
        #expect(identities(note) == [HighlightIdentity(noteID: "n", blockID: "k1", text: "parola", occurrence: 1)])
    }

    @Test func aHighlightWithoutAnIdHasNoIdentityYet() {
        #expect(identities("---\nradica_source_id: n\n---\nUna ==parola== qui.\n").isEmpty)
        #expect(identities("Una ==parola== qui. ^k1\n").isEmpty)
    }

    @Test func theBlockIdIsNotPartOfTheReadableText() {
        let highlight = HighlightParser.highlights(in: "Una ==parola== qui. ^k3x9fa\n").first
        #expect(highlight?.blockID == "k3x9fa")
        #expect(highlight?.sentence == "Una ==parola== qui.")
        #expect(highlight?.paragraph == "Una parola qui.")
    }

    @Test func aParagraphWithoutAnIdReportsNone() {
        #expect(HighlightParser.highlights(in: "Una ==parola== qui.\n").first?.blockID == nil)
    }
}

struct DuplicateIdTests {
    private func source(_ path: String, id: String?, processed: TimeInterval?, highlights: Bool = true) -> Source {
        let note = VaultNote(url: URL(filePath: "/vault/\(path)"), path: path)
        let found = highlights ? [Highlight(text: "a", sentence: "a", paragraph: "a", blockKind: .paragraph,
                                            blockID: "k", occurrence: 1)] : []
        return Source(note: note, highlights: found, state: .ready, sourceID: id,
                      processedAt: processed.map { Date(timeIntervalSince1970: $0) })
    }

    @Test func theNoteProcessedFirstKeepsTheId() {
        let sources = [source("sources/b.md", id: "x", processed: 200), source("sources/a.md", id: "x", processed: 100)]
        #expect(SourceProcessing.notesNeedingNewID(in: sources).map(\.note.path) == ["sources/b.md"])
    }

    @Test func aTieGoesToThePathThatSortsFirst() {
        let sources = [source("sources/b.md", id: "x", processed: 100), source("sources/a.md", id: "x", processed: 100)]
        #expect(SourceProcessing.notesNeedingNewID(in: sources).map(\.note.path) == ["sources/b.md"])
    }

    @Test func differentIdsAreLeftAlone() {
        let sources = [source("sources/a.md", id: "x", processed: 1), source("sources/b.md", id: "y", processed: 1)]
        #expect(SourceProcessing.notesNeedingNewID(in: sources).isEmpty)
    }

    @Test func notesWithoutHighlightsAreLeftOut() {
        let sources = [source("sources/a.md", id: "x", processed: 1), source("sources/b.md", id: "x", processed: 2, highlights: false)]
        #expect(SourceProcessing.notesNeedingNewID(in: sources).isEmpty)
    }
}
