import SwiftUI

/// The words on top. The time, mode and actions share the line below.
struct HistoryRow: View {
    let item: HistoryItem
    let onCopy: () -> Void
    let onTogglePin: () -> Void
    let onRemove: () -> Void
    @State private var isCopied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(item.text)
                .font(.system(size: 14))
                .foregroundStyle(Theme.text)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Text(Self.dates.string(from: item.createdAt))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                Tag(title: item.mode.title)
                Spacer()
                HStack(spacing: 2) {
                    IconButton(title: isCopied ? "Copied" : "Copy", systemImage: isCopied ? "checkmark" : "doc.on.doc.fill", action: copy)
                    IconButton(title: item.isPinned ? "Unpin" : "Pin", systemImage: item.isPinned ? "pin.slash.fill" : "pin.fill", action: onTogglePin)
                    IconButton(title: "Delete", systemImage: "trash.fill", action: onRemove)
                }
            }
            .frame(height: 32)
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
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
