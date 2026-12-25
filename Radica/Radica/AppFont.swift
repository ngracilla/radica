import CoreText
import SwiftUI
import UIKit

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

    /// The serif leaning to the right: there is no italic face in the app, so `italic()` does nothing with it.
    static func slantedSerif(size: CGFloat, relativeTo style: UIFont.TextStyle, textSize: DynamicTypeSize) -> Font {
        _ = isRegistered
        let slant = CGAffineTransform(a: 1, b: 0, c: 0.21, d: 1, tx: 0, ty: 0)
        let descriptor = UIFontDescriptor(name: serifName, size: size).withMatrix(slant)
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(textSize))
        return Font(UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(descriptor: descriptor, size: size), compatibleWith: traits))
    }
}
