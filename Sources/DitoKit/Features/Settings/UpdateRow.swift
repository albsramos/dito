import SwiftUI

/// Your version, and a button that looks for a newer one.
struct UpdateRow: View {
    let store: UpdateStore
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                // There's always a second line, so an answer changes the words and moves nothing.
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .contentTransition(.opacity)
            Spacer()
            action
        }
        .frame(minHeight: 40)
    }

    private var title: String {
        if case .available(let version) = store.state { "Dito \(version.title) is available" } else { "Dito \(store.current.title)" }
    }

    private var detail: String {
        switch store.state {
        case .idle, .checking: "Dito looks for a new version only when you ask."
        case .upToDate: "You have the latest version."
        case .failed: "Couldn't check. Make sure you're online and try again."
        case .available: "You have \(store.current.title). Once it's downloaded, quit Dito, open the file and drag the new Dito to Applications."
        }
    }

    @ViewBuilder private var action: some View {
        if case .available = store.state {
            Button("Download") { openURL(UpdateStore.download) }
                .buttonStyle(PrimaryButtonStyle())
                .frame(width: 110)
                .transition(.opacity)
        } else {
            let isChecking = store.state == .checking
            Button { Task { await store.check() } } label: {
                // Both words take their place, so the button keeps its width.
                ZStack {
                    Text("Check for updates").opacity(isChecking ? 0 : 1)
                    Text("Checking").opacity(isChecking ? 1 : 0)
                }
            }
            .buttonStyle(OutlineButtonStyle())
            .disabled(isChecking)
            .accessibilityLabel(isChecking ? "Checking" : "Check for updates")
            .transition(.opacity)
        }
    }
}
