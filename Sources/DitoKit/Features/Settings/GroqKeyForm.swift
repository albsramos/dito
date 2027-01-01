import SwiftUI

/// Where you paste the key for Groq. It's checked before it's saved.
struct GroqKeyForm: View {
    let store: ModelStore
    let model: SpeechModel
    let action: String
    @State private var key = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SecureField("Groq API key", text: $key, prompt: Text("Paste your Groq API key").foregroundStyle(Theme.secondaryText))
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .foregroundStyle(Theme.text)
                .focused($isFocused)
                .onSubmit(connect)
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(Theme.raised, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(isFocused ? Theme.secondaryText : Theme.border) }
            HStack(spacing: 14) {
                Button(store.isConnecting ? "Checking" : action, action: connect)
                    .buttonStyle(PrimaryButtonStyle())
                    .frame(width: 170)
                    .disabled(key.isEmpty || store.isConnecting)
                Link("Get a key", destination: URL(string: "https://console.groq.com/keys")!)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.text)
            }
        }
    }

    private func connect() { Task { await store.connect(model, key: key) } }
}
