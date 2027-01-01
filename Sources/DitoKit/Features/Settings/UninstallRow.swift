import SwiftUI

struct UninstallRow: View {
    let store: UninstallStore
    @State private var isAsking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Text("Deletes the speech models, your history, your keys and your settings, then moves Dito to the Trash.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button("Uninstall…") { isAsking = true }
                    .buttonStyle(OutlineButtonStyle())
                    .disabled(!store.isAvailable)
            }
            if let problem = store.problem { Notice(text: problem) }
        }
        .alert("Uninstall Dito?", isPresented: $isAsking) {
            Button("Uninstall", role: .destructive, action: store.uninstall)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("""
                The speech models, all your history, your keys and your settings are deleted for good. Another app that uses the same \
                models would have to download them again.

                Afterwards, you can remove Dito from Microphone and Accessibility in System Settings, under Privacy & Security.
                """)
        }
    }
}
