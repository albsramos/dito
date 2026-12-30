import SwiftUI

struct HistoryView: View {
    let store: HistoryStore
    /// How to start talking, such as "Tap Talk to begin."
    let startHint: String
    let onCopy: (String) -> Void
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced
    @State private var query = ""
    @State private var isAskingToDelete = false
    @State private var isDeleteFailing = false

    var body: some View {
        let matches = store.matching(query)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchField(text: $query)
                if !store.items.isEmpty {
                    Button("Delete all") { isAskingToDelete = true }.buttonStyle(OutlineButtonStyle())
                }
            }
            .padding(EdgeInsets(top: 12, leading: 22, bottom: 8, trailing: 22))
            if store.isSaveFailing {
                caption("Dito can't save your history right now. Check that your disk isn't full.")
            }
            if isDeleteFailing { caption("Dito couldn't delete your history. Try again.") }
            if !store.isKept, !store.items.isEmpty { caption("History is off, so new dictations aren't saved here.") }
            if matches.isEmpty {
                Text(emptyMessage)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        section("Pinned", matches.filter(\.isPinned))
                        section("Recent", matches.filter { !$0.isPinned })
                    }
                    .padding(EdgeInsets(top: 0, leading: 22, bottom: 16, trailing: 14))
                    // A new note drops in from the wave above.
                    .animation(isMotionReduced ? nil : .smooth(duration: 0.5), value: store.items.count)
                }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if store.lastRemoved != nil { UndoToast { store.undoRemove() }.padding(16) }
        }
        .alert("Delete all your history?", isPresented: $isAskingToDelete) {
            Button("Delete all", role: .destructive, action: removeAll)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Every note is deleted from this \(Device.name), including pinned ones. This can't be undone.")
        }
    }

    private var emptyMessage: String {
        if !query.isEmpty { return "Nothing matches that search." }
        return store.isKept
            ? "Nothing here yet. \(startHint)"
            : "History is off. You can turn it on in Settings."
    }

    private func removeAll() {
        do {
            try store.removeAll()
            query = ""
            isDeleteFailing = false
        } catch {
            isDeleteFailing = true
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(Theme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 22)
            .padding(.bottom, 4)
    }

    @ViewBuilder private func section(_ title: String, _ items: [HistoryItem]) -> some View {
        if !items.isEmpty {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.secondaryText)
                .padding(.top, 14)
                .padding(.bottom, 4)
                .accessibilityAddTraits(.isHeader)
            ForEach(items) { item in
                HistoryRow(item: item) {
                    onCopy(item.text)
                } onTogglePin: {
                    store.togglePin(item.id)
                } onRemove: {
                    store.remove(item.id)
                }
                .transition(.offset(y: -24).combined(with: .opacity))
            }
        }
    }
}

private struct SearchField: View {
    @Binding var text: String
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("Search history", text: $text, prompt: Text("Search history").foregroundStyle(Theme.secondaryText))
            .textFieldStyle(.plain)
            .font(.system(size: 14))
            .foregroundStyle(Theme.text)
            .focused($isFocused)
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(Theme.raised, in: .rect(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8).strokeBorder(isFocused ? Theme.secondaryText : Theme.border)
            }
    }
}

private struct UndoToast: View {
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 18) {
            Text("Note deleted").font(.system(size: 13)).foregroundStyle(Theme.text)
            Button("Undo", action: onUndo).buttonStyle(OutlineButtonStyle())
        }
        .padding(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 6))
        .background(Theme.raised, in: .rect(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.border) }
        .shadow(color: .black.opacity(0.18), radius: 12, y: 8)
    }
}
