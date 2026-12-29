import SwiftUI

/// Whether what you say is kept, and for how long.
struct HistorySettings: View {
    let store: HistoryStore
    @State private var candidate = HistoryLifetime.forever
    @State private var isAsking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Keep history").foregroundStyle(Theme.text)
                Spacer()
                Toggle("Keep history", isOn: Binding { store.isKept } set: { store.keep($0) })
                    .tint(Theme.accent)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            .frame(height: 40)
            if store.isKept {
                HStack {
                    Text("Delete notes").foregroundStyle(Theme.text)
                    Spacer()
                    Dropdown(
                        name: "Delete notes", options: HistoryLifetime.allCases, selection: store.lifetime,
                        title: \.title, onSelect: choose)
                }
                .frame(height: 40)
            }
            Text(store.isKept
                ? "Saved only on this \(Device.name). Pinned notes are never deleted automatically."
                : "New dictations aren't saved. Notes you already have stay until you delete them.")
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }
        .font(.system(size: 14))
        .alert("Delete older notes?", isPresented: $isAsking) {
            Button("Delete", role: .destructive) { store.choose(candidate) }
            Button("Cancel", role: .cancel) {}
        } message: {
            let count = store.expired(after: candidate).count
            Text("\(count == 1 ? "1 note is" : "\(count) notes are") older than that and will be deleted now. This can't be undone.")
        }
    }

    private func choose(_ lifetime: HistoryLifetime) {
        candidate = lifetime
        if store.expired(after: lifetime).isEmpty { store.choose(lifetime) } else { isAsking = true }
    }
}
