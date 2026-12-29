import SwiftUI

/// A small square button with only an icon.
struct IconButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13))
                .foregroundStyle(isHovered ? Theme.text : Theme.secondaryText)
                .frame(width: 32, height: 32)
                .background(isHovered ? Theme.hover : .clear, in: .rect(cornerRadius: 8))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(title)
        .accessibilityLabel(title)
    }
}

struct Tag: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 8)
            .frame(height: 20)
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.border) }
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(configuration.isPressed ? Theme.hover : Theme.background, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.border) }
            .contentShape(.rect)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(Theme.accent.opacity(configuration.isPressed || !isEnabled ? 0.8 : 1), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
    }
}

/// A dropdown as wide as the selected language.
struct LanguagePicker: View {
    let selection: SpokenLanguage
    let onSelect: (SpokenLanguage) -> Void

    var body: some View {
        Menu {
            ForEach(SpokenLanguage.allCases) { language in
                Button(language.title) { onSelect(language) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(selection.title).font(.system(size: 14))
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(Theme.raised, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.border) }
            .contentShape(.rect)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("Language")
        .accessibilityValue(selection.title)
    }
}
