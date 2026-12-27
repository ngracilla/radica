import Testing
@testable import Radica

/// Prints what Apple's language tools read on the device that runs it. The Simulator returns no readings
/// for Italian, so run it on an iPhone: choose the iPhone in Xcode and click the diamond beside the test.
/// The sentences are invented.
struct LanguageToolsProbeTests {
    @Test func printReadings() {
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
