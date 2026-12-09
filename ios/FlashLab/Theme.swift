import CoreText
import SwiftUI

/// Studio colours: seamless-paper grey, meter-body charcoal, LCD grey-green and a trigger red.
enum Theme {
    static let paper = Color(light: 0xD8D5CF, dark: 0x191918)
    static let ink = Color(light: 0x151514, dark: 0xECEBE7)
    static let mute = Color(light: 0x55534F, dark: 0xA5A39D)
    static let line = Color(light: 0xB2AEA6, dark: 0x3A3936)
    static let body = Color(hex: 0x1E1F1F)
    static let bodyText = Color(hex: 0xE9E8E3)
    static let bodyMute = Color(hex: 0x9B9A95)
    static let lcd = Color(hex: 0xC4CCBD)
    static let lcdInk = Color(hex: 0x1B2119)
    static let red = Color(hex: 0xE2362B)
    static let ok = Color(light: 0x1F6B3A, dark: 0x7FD49B)

    static func mono(_ size: CGFloat, bold: Bool = false, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(bold ? "ChivoMono-SemiBold" : "ChivoMono-Regular", size: size, relativeTo: style)
    }

    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy).width(.condensed) }
    static let label = Font.system(.subheadline, weight: .semibold).width(.condensed)

    static func registerFonts() {
        for name in ["ChivoMono-Regular", "ChivoMono-SemiBold"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

/// A square-cornered chip used for presets and modifiers.
struct Chip: View {
    let title: String
    let selected: Bool
    var mono = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(mono ? Theme.mono(13, relativeTo: .footnote) : .system(.subheadline).width(.condensed))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(selected ? Theme.paper : Theme.ink)
                .background(selected ? Theme.ink : .clear, in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(selected ? Theme.ink : Theme.line))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
