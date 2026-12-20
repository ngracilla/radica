import CoreText
import SwiftUI

/// The bundled Instrument Serif face (see Fonts/OFL.txt).
nonisolated enum AppFont {
    static let serifName = "InstrumentSerif-Regular"

    /// Registers the font with the app process the first time it is read.
    static let isRegistered: Bool = {
        guard let url = Bundle.main.url(forResource: serifName, withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    static func serif(size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        _ = isRegistered
        return .custom(serifName, size: size, relativeTo: style)
    }
}
