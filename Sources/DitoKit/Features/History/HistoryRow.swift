import SwiftUI

/// How it sounded, the words, and a line with the time, mode and actions.
struct HistoryRow: View {
    let item: HistoryItem
    /// Off where the day is already clear.
    let isDateShown: Bool
    let search: Search
    let onCopy: () -> Void
    let onTogglePin: () -> Void
    let onRemove: () -> Void
    @State private var isCopied = false
    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            NoteWave(item: item, isMoving: isHovered).frame(width: Self.waveWidth, height: 44).padding(.top, -4)
            // On a very wide window the lines stay readable and the buttons stay near the words.
            details.frame(maxWidth: 820)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .contentShape(.rect)
        .onHover { isHovered = $0 }
    }

    #if os(macOS)
    private static let waveWidth = 92.0
    #else
    private static let waveWidth = 60.0
    #endif

    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            ExpandableText(text: item.text, search: search)
            HStack(spacing: 10) {
                Text(isDateShown ? Self.dates.string(from: item.createdAt) : item.createdAt.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                Tag(title: item.mode.title)
                Spacer()
                HStack(spacing: 2) {
                    IconButton(title: isCopied ? "Copied" : "Copy", systemImage: isCopied ? "checkmark" : "square.on.square", action: copy)
                    IconButton(title: item.isPinned ? "Unpin" : "Pin", systemImage: item.isPinned ? "pin.slash.fill" : "pin.fill", action: onTogglePin)
                    IconButton(title: "Delete", systemImage: "trash.fill", action: onRemove)
                }
            }
            .frame(height: 32)
        }
    }

    private func copy() {
        onCopy()
        isCopied = true
        Task {
            try? await Task.sleep(for: .seconds(1.4))
            isCopied = false
        }
    }

    /// Writes "Today" and "Yesterday" where it can.
    private static let dates: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()
}
