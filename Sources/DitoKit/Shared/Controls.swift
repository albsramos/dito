import SwiftUI

extension View {
    /// In the middle of a wide window, and never too wide to read.
    func inColumn() -> some View { frame(maxWidth: Theme.columnWidth).frame(maxWidth: .infinity) }
}

/// A small square button with only an icon.
struct IconButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void
    @State private var isHovered = false

    #if os(macOS)
    private static let size = 32.0
    #else
    /// Fingers need more room than a pointer.
    private static let size = 42.0
    #endif

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13))
                .foregroundStyle(isHovered ? Theme.text : Theme.secondaryText)
                .frame(width: Self.size, height: Self.size)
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

/// A small blue button for the one thing to do next.
struct AccentPill: View {
    let title: String
    let isBusy: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .fixedSize()
                .padding(.horizontal, 18)
                .frame(height: 32)
                .background(Theme.accent.opacity(isBusy ? 0.6 : 1), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.text)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(configuration.isPressed ? Theme.hover : Theme.background, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.border) }
            .contentShape(.rect)
    }
}

/// As wide as its tile, for choices that are equally good.
struct WideButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(Theme.text.opacity(isEnabled ? 1 : 0.5))
            .frame(maxWidth: .infinity)
            .frame(height: 40)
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

/// A dropdown as wide as the selected option.
struct Dropdown<Option: Identifiable>: View {
    let name: String
    let options: [Option]
    let selection: Option
    let title: (Option) -> String
    let onSelect: (Option) -> Void

    var body: some View {
        Menu {
            ForEach(options) { option in
                Button(title(option)) { onSelect(option) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(title(selection)).font(.system(size: 14))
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
        .accessibilityLabel(name)
        .accessibilityValue(title(selection))
    }
}

struct LanguagePicker: View {
    let selection: SpokenLanguage
    let onSelect: (SpokenLanguage) -> Void

    var body: some View {
        Dropdown(name: "Language", options: SpokenLanguage.allCases, selection: selection, title: \.title, onSelect: onSelect)
    }
}

/// A short message in a grey box.
struct Notice: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(Theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Theme.hover, in: .rect(cornerRadius: 8))
    }
}
