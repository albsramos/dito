import SwiftUI

/// The names and terms Whisper should know how to spell.
struct WordsEditor: View {
    let store: ModelStore
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Your words").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Text(caption).font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
            }
            TextField(
                "Your words", text: Binding(get: { store.words }, set: store.setWords),
                prompt: Text("useEffect, FastAPI, Kubernetes").foregroundStyle(Theme.secondaryText), axis: .vertical
            )
            .lineLimit(5, reservesSpace: true)
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .foregroundStyle(Theme.text)
            .focused($isFocused)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Theme.raised, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(isFocused ? Theme.secondaryText : Theme.border) }
        }
    }

    private var caption: String {
        let list = Vocabulary(store.words)
        return list.used.count == list.words.count
            ? "Names and terms to spell your way, with commas between them. Sent to Groq with each recording."
            : "Whisper has room for the first \(list.used.count) of your \(list.words.count) words."
    }
}
