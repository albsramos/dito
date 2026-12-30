import SwiftUI

/// Each permission, whether it's on, and a button that goes straight to its switch.
struct PermissionRows: View {
    let store: PermissionStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Permission.allCases) { row($0) }
            if store.statuses.values.contains(.denied) {
                Text("In the list that opens, turn on the switch next to Dito. If it's already on, turn it off and on again.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
        }
        .task {
            while !Task.isCancelled {
                store.refresh()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func row(_ permission: Permission) -> some View {
        HStack(spacing: 14) {
            Image(systemName: permission == .microphone ? "mic" : "keyboard")
                .font(.system(size: 20))
                .foregroundStyle(Theme.text)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(permission.title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Text(permission.purpose)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if store.statuses[permission] == .allowed {
                Label("Allowed", systemImage: "checkmark")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.text)
            } else {
                Button(store.statuses[permission] == .notAsked ? "Allow" : "Open System Settings") {
                    Task { await store.request(permission) }
                }
                .buttonStyle(OutlineButtonStyle())
                .accessibilityLabel("Allow \(permission.title)")
            }
        }
        .frame(minHeight: 56)
    }
}
