import SwiftUI

/// Your day on top, your notes below.
struct HistoryView: View {
    let store: HistoryStore
    let dictation: DictationStore?
    /// How to start talking, such as "Press ⌥ Space and talk."
    let startHint: String
    let onCopy: (String) -> Void
    @State private var browser: HistoryBrowser
    @State private var height = 0.0
    @State private var edge = 0.0
    @State private var isAskingToDelete = false
    @State private var isDeleteFailing = false
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    init(
        store: HistoryStore, dictation: DictationStore? = nil, startHint: String, query: String = "", isSearchAsked: Bool = false,
        range: DayRange? = nil, onCopy: @escaping (String) -> Void
    ) {
        self.store = store
        self.dictation = dictation
        self.startHint = startHint
        self.onCopy = onCopy
        let browser = HistoryBrowser(store: store)
        browser.query = query
        browser.isSearchAsked = isSearchAsked
        if let range { browser.select(range) }
        _browser = State(initialValue: browser)
    }

    /// The list moves only when one of these changes, not with every letter of a search.
    private struct Change: Equatable {
        let day: Date
        let picked: Set<UUID>
        let range: DayRange?
        let count: Int
    }

    var body: some View {
        let change = Change(day: browser.day, picked: browser.picked, range: browser.range, count: store.items.count)
        VStack(spacing: 0) {
            // The line grows with a big window.
            HistoryHeader(
                browser: browser, dictation: dictation, lineHeight: min(230, max(116, height * 0.17)),
                isDeleteShown: !store.items.isEmpty
            ) { isAskingToDelete = true }
            if store.isSaveFailing {
                caption("Dito can't save your history right now. Check that your disk isn't full.")
            }
            if isDeleteFailing { caption("Dito couldn't delete your history. Try again.") }
            if !store.isKept, !store.items.isEmpty { caption("History is off, so new dictations aren't saved here.") }
            list.animation(isMotionReduced ? nil : .smooth(duration: 0.5), value: change)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onGeometryChange(for: Double.self) { $0.size.height } action: { height = $0 }
        .contentShape(.rect)
        .onTapGesture {
            browser.showAll()
            browser.isSearchAsked = false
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
        // Never keep listening where you can't see it.
        .onDisappear {
            guard let dictation, dictation.isInWindow, dictation.phase.isActive else { return }
            Task { await dictation.finish() }
        }
    }

    @ViewBuilder private var list: some View {
        let pinned = browser.pinned, notes = browser.notes
        if pinned.isEmpty, notes.isEmpty {
            Text(emptyMessage)
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if !pinned.isEmpty { title("Pinned") }
                    rows(pinned, isDateShown: true)
                    if !pinned.isEmpty, !notes.isEmpty { title("Today") }
                    rows(notes, isDateShown: browser.isSearching)
                    if !browser.picked.isEmpty {
                        Button("Show all", action: browser.showAll)
                            .buttonStyle(OutlineButtonStyle())
                            .keyboardShortcut(.cancelAction)
                            .padding(.top, 12)
                            .transition(.opacity)
                    }
                }
                .padding(EdgeInsets(top: 0, leading: 22, bottom: 16, trailing: 14))
                .inColumn()
                .onGeometryChange(for: Double.self) {
                    ScrollEdge.strength(contentTop: $0.frame(in: .scrollView).minY)
                } action: { edge = $0 }
            }
            .fadesAtScrollEdge(edge)
        }
    }

    private func rows(_ items: [HistoryItem], isDateShown: Bool) -> some View {
        let search = Search(browser.query)
        return ForEach(items) { item in
            HistoryRow(
                item: item, isDateShown: isDateShown, search: search, edge: edge, isDimmed: browser.isOutside(item)
            ) {
                onCopy(item.text)
            } onTogglePin: {
                store.togglePin(item.id)
            } onRemove: {
                store.remove(item.id)
            }
            .onHover { browser.pointed = $0 ? [item.id] : [] }
            // A new note drops in from the line above.
            .transition(.offset(y: -24).combined(with: .opacity))
        }
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.secondaryText)
            .padding(.top, 10)
            .blursAtScrollEdge(edge)
            .accessibilityAddTraits(.isHeader)
    }

    private var emptyMessage: String {
        if browser.isSearching { return "Nothing matches that search." }
        return store.isKept ? "Nothing here yet. \(startHint)" : "History is off. You can turn it on in Settings."
    }

    private func removeAll() {
        do {
            try store.removeAll()
            browser.showToday()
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
            .inColumn()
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
