import SwiftUI

/// A shortcut drawn as the keys on the keyboard.
struct KeyCaps: View {
    let shortcut: Shortcut

    var body: some View {
        HStack(spacing: 4) {
            ForEach(shortcut.keys, id: \.self) { KeyCap(name: $0) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(shortcut.title)
    }
}

private struct KeyCap: View {
    let name: String

    var body: some View {
        Text(name)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 8)
            .frame(minWidth: 28, minHeight: 26)
            .background(Theme.raised, in: .rect(cornerRadius: 6))
            // The border is thicker at the bottom, like the edge of a key.
            .padding(EdgeInsets(top: 1, leading: 1, bottom: 3, trailing: 1))
            .background(Theme.border, in: .rect(cornerRadius: 7))
    }
}
