import SwiftUI

/// The design tokens. Views take their colours from here, never from literals.
enum Theme {
    static let background = dynamic(light: 0xFFFFFF, dark: 0x0A0A0A)
    static let sidebar = dynamic(light: 0xFAFAFA, dark: 0x141414)
    static let raised = dynamic(light: 0xFFFFFF, dark: 0x141414)
    static let text = dynamic(light: 0x09090B, dark: 0xFAFAFA)
    static let secondaryText = dynamic(light: 0x63636B, dark: 0xA3A3A3)
    static let rule = dynamic(light: 0xE4E4E7, dark: 0x262626)
    static let border = dynamic(light: 0xD4D4D8, dark: 0x3A3A3A)
    static let hover = dynamic(light: 0xF0F0F2, dark: 0x262626)
    /// Behind words you searched for.
    static let highlight = dynamic(light: 0xFFE2A0, dark: 0x6B4A12)
    /// For primary buttons only.
    static let accent = Color(hex: 0x1F5CFF)

    /// Notes and settings grow to this width, then stay in the middle of a wider window.
    static let columnWidth = 1080.0

    /// Settings that are only a line or two look lost any wider.
    static let pageWidth = 680.0

    /// The wave's threads on a white window, deep enough to see.
    static let waveOnLight: [Color] = [0xF2542D, 0xF0A020, 0x1E9BD7, 0xE8577A, 0x7A6BD8].map { Color(hex: $0) }

    /// The same threads once a range is picked: grey, so the stretch inside the lens keeps the colour.
    static let waveMutedOnLight: [Color] = [0x8E8E93, 0xA1A1A6, 0x7C7C82, 0x98989E, 0x86868C].map { Color(hex: $0) }
    static let waveMutedOnDark: [Color] = [0x8A8A8A, 0x9A9A9A, 0x747474, 0x909090, 0x7E7E7E].map { Color(hex: $0) }

    /// Where your voice goes: green if it stays on this Mac, amber if it leaves.
    enum Place {
        static let stays = dynamic(light: 0x11693F, dark: 0x6EE7A8)
        static let staysFill = dynamic(light: 0xE4F6EC, dark: 0x14291F)
        static let staysBorder = dynamic(light: 0xB5E3C9, dark: 0x1F4A35)
        static let leaves = dynamic(light: 0x855000, dark: 0xFFC56B)
        static let leavesFill = dynamic(light: 0xFDF1DC, dark: 0x2B2113)
        static let leavesBorder = dynamic(light: 0xF1D6A4, dark: 0x4A3719)
    }

    /// The providers' own colours, only for their marks.
    enum Brand {
        static let groq = Color(hex: 0xF55036)
        static let deepgram = Color(hex: 0x13EF93)
        static let elevenLabs = Color(hex: 0xEDEDED)
        static let onDark = Color.white
        static let onLight = Color(hex: 0x0A0A0A)
    }

    /// The frosted lens over a selected stretch of the day line.
    enum Lens {
        static let fill = Color.white.opacity(0.07)
        static let fillOnLight = Color.white.opacity(0.42)
        static let hairline = Color.white.opacity(0.22)
        static let hairlineOnLight = Color.black.opacity(0.10)
        static let notch = Color.white.opacity(0.78)
        static let notchOnLight = Color.black.opacity(0.38)
        static let chip = dynamic(light: 0xF4F4F5, dark: 0x1C1C1E)
        static let shadow = Color.black.opacity(0.28)
        static let dimmed = 0.28
    }

    /// The notch is black in both themes, so its colours don't change.
    enum Notch {
        static let text = Color(hex: 0xFAFAFA)
        static let secondaryText = Color(hex: 0xA3A3A3)
        static let selected = Color(hex: 0x2E2E2E)
        static let ripple: [Color] = [0xFF6B4A, 0xFFBE5C, 0x5CD6FF, 0xFF8496, 0xFFF0D7].map { Color(hex: $0) }
    }

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        #if os(macOS)
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(Color(hex: isDark ? dark : light))
        })
        #else
        Color(uiColor: UIColor { UIColor(Color(hex: $0.userInterfaceStyle == .dark ? dark : light)) })
        #endif
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
