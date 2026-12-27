import Testing
@testable import Radica

/// Prints what Apple's language tools read on the device that runs it. The Simulator returns no readings
/// for Italian, so run it on an iPhone: choose the iPhone in Xcode and click the diamond beside the test.
/// The sentences are invented.
struct LanguageToolsProbeTests {
    /// The request's outcomes, or one line saying there was no answer.
    private func languageData(within limit: Duration) async -> [String] {
        let (answers, continuation) = AsyncStream.makeStream(of: [String].self)
        Task { continuation.yield(await AppleLanguageTools.requestLanguageData()) }
        Task {
            try? await Task.sleep(for: limit)
            continuation.yield(["no answer within \(limit)"])
        }
        return await answers.first { _ in true } ?? []
    }

    @Test func printReadings() async {
        // The Simulator never answers the request, so only a device is asked.
        #if !targetEnvironment(simulator)
        for outcome in await languageData(within: .seconds(60)) {
            print("READINGS data \(outcome)")
        }
        #endif
        let sentences = [
            "Lei mi diede la colpa di tutto.",
            "Il gatto porta una lettera alla porta.",
            "Ieri abbiamo mangiato due mele rosse.",
        ]
        for sentence in sentences {
            let readings = AppleLanguageTools().readings(in: sentence, range: sentence.startIndex..<sentence.endIndex)
            print("READINGS \(sentence)")
            for reading in readings {
                print("READINGS   \(reading.surface): lemma \(reading.lemma ?? "none"), kind \(reading.kind?.rawValue ?? "none")")
            }
        }
    }
}
