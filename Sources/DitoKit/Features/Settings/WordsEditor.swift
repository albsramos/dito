#if os(macOS)
import SwiftUI

/// The names and terms an online model should know how to spell.
struct WordsEditor: View {
    let store: ModelStore
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Put commas between them, or each on its own line.").font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
            TextField(
                "Your words", text: Binding(get: { store.words }, set: store.setWords),
                prompt: Text("useEffect, FastAPI, Kubernetes").foregroundStyle(Theme.secondaryText), axis: .vertical
            )
            .lineLimit(7, reservesSpace: true)
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .foregroundStyle(Theme.text)
            .focused($isFocused)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Theme.raised, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(isFocused ? Theme.secondaryText : Theme.border) }
            Text(caption).font(.system(size: 13)).foregroundStyle(Theme.secondaryText).fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Who gets the words, and how many of them.
    private var caption: String {
        guard let provider = store.defaultModel?.provider else {
            return "Only online models use these. The models on this Mac can't learn new words yet."
        }
        let list = Vocabulary(store.words)
        let room = list.used.count == list.words.count
            ? "Sent to \(provider.name) with each recording."
            : "There's room for the first \(list.used.count) of your \(list.words.count) words. They're sent to \(provider.name) with each recording."
        return provider == .elevenLabs && !list.words.isEmpty ? "\(room) ElevenLabs charges extra for them." : room
    }
}
#endif
