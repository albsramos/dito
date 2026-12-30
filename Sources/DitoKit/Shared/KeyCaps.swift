import SwiftUI

/// A shortcut drawn as the keys on the keyboard, big enough to press.
struct KeyCaps: View {
    let shortcut: Shortcut
    var isPressed = false

    var body: some View {
        HStack(spacing: 8) {
            ForEach(shortcut.keys, id: \.self) { KeyCap(name: $0, isPressed: isPressed) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(shortcut.title)
    }
}

private struct KeyCap: View {
    let name: String
    let isPressed: Bool

    var body: some View {
        Text(name)
            .font(.system(size: name.count == 1 ? 20 : 14, weight: .medium))
            .foregroundStyle(Theme.text)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, name.count == 1 ? 8 : 22)
            .frame(minWidth: 52, minHeight: 50)
            .background(Theme.raised, in: .rect(cornerRadius: 10))
            // The border is thicker at the bottom, like the edge of a key.
            .padding(EdgeInsets(top: 1, leading: 1, bottom: isPressed ? 1 : 5, trailing: 1))
            .background(Theme.border, in: .rect(cornerRadius: 11))
            .padding(.top, isPressed ? 4 : 0)
    }
}
