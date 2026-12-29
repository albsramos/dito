import SwiftUI

/// Your version, and a button that looks for a newer one.
struct UpdateRow: View {
    let store: UpdateStore
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                if let detail {
                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            action
        }
        .frame(minHeight: 40)
    }

    private var title: String {
        if case .available(let version) = store.state { "Dito \(version.title) is available" } else { "Dito \(store.current.title)" }
    }

    private var detail: String? {
        switch store.state {
        case .idle, .checking: nil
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
        } else {
            Button(store.state == .checking ? "Checking" : "Check for updates") { Task { await store.check() } }
                .buttonStyle(OutlineButtonStyle())
                .disabled(store.state == .checking)
        }
    }
}
