#if os(macOS)
import SwiftUI

/// A small square that stands for a provider. Not its logo.
struct ProviderMark: View {
    let provider: Provider
    var size = 32.0

    var body: some View {
        mark
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background(fill, in: .rect(cornerRadius: size * 0.25))
            .overlay { if isOutlined { RoundedRectangle(cornerRadius: size * 0.25).strokeBorder(Theme.border) } }
            .accessibilityHidden(true)
    }

    @ViewBuilder private var mark: some View {
        switch provider {
        case .groq: letter("G")
        case .openAI: Image(systemName: "circle.circle").font(.system(size: size * 0.44, weight: .semibold))
        case .deepgram: letter("D")
        case .elevenLabs: letter("II")
        case .custom: Image(systemName: "server.rack").font(.system(size: size * 0.38, weight: .medium))
        }
    }

    private func letter(_ text: String) -> some View { Text(text).font(.system(size: size * 0.44, weight: .bold)) }

    private var isOutlined: Bool { provider == .openAI || provider == .custom }

    private var ink: Color {
        switch provider {
        case .groq: Theme.Brand.onDark
        case .deepgram, .elevenLabs: Theme.Brand.onLight
        case .openAI, .custom: Theme.text
        }
    }

    private var fill: Color {
        switch provider {
        case .groq: Theme.Brand.groq
        case .deepgram: Theme.Brand.deepgram
        case .elevenLabs: Theme.Brand.elevenLabs
        case .openAI, .custom: Theme.background
        }
    }
}
#endif
