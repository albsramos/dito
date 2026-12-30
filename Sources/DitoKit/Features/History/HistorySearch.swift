import SwiftUI

/// A magnifier that unfolds into a search field when you point at it, click it or press ⌘F. It folds away again when
/// you leave it empty.
struct HistorySearch: View {
    @Binding var text: String
    /// Someone asked for it, so it stays open without the pointer.
    @Binding var isAsked: Bool
    /// On a line of its own, as wide as the window.
    var isAlwaysOpen = false
    @State private var isHovered = false
    @State private var isHeldOpen = false
    @FocusState private var isFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    private var isOpen: Bool { isAlwaysOpen || isAsked || isHeldOpen || isFocused || !text.isEmpty }

    var body: some View {
        HStack(spacing: 0) {
            IconButton(title: Self.title, systemImage: "magnifyingglass", action: open)
                .keyboardShortcut("f", modifiers: .command)
            if isOpen {
                field.transition(.opacity)
                if !text.isEmpty { IconButton(title: "Clear search", systemImage: "xmark", action: close) }
            }
        }
        .frame(maxWidth: isAlwaysOpen ? .infinity : isOpen ? 300 : nil)
        .background(isOpen ? Theme.raised : .clear, in: .rect(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(isFocused ? Theme.secondaryText : Theme.border)
                .opacity(isOpen ? 1 : 0)
        }
        .clipShape(.rect(cornerRadius: 8))
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .animation(isMotionReduced ? nil : .smooth(duration: 0.35), value: isOpen)
        .task(id: isHovered) {
            // A moment's patience, so slipping off the edge doesn't close it.
            if !isHovered { try? await Task.sleep(for: .seconds(0.4)) }
            if !Task.isCancelled { isHeldOpen = isHovered }
        }
        .onChange(of: isAsked) { _, isAsked in
            if !isAsked { isFocused = false }
        }
        .onChange(of: isFocused) { _, isFocused in
            if !isFocused { isAsked = false }
        }
    }

    private var field: some View {
        TextField("Search history", text: $text, prompt: Text("Search history").foregroundStyle(Theme.secondaryText))
            .textFieldStyle(.plain)
            .font(.system(size: 14))
            .foregroundStyle(Theme.text)
            .focused($isFocused)
            .padding(.trailing, 10)
            .task { if isAsked { isFocused = true } }
            #if os(macOS)
            .onExitCommand(perform: close)
            #endif
    }

    private func open() {
        isAsked = true
        isFocused = true
    }

    private func close() {
        text = ""
        isAsked = false
        isFocused = false
    }

    #if os(macOS)
    private static let title = "Search history (⌘F)"
    #else
    private static let title = "Search history"
    #endif
}
