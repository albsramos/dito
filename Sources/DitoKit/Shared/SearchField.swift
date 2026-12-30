import SwiftUI

struct SearchField: View {
    let name: String
    @Binding var text: String
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(name, text: $text, prompt: Text(name).foregroundStyle(Theme.secondaryText))
            .textFieldStyle(.plain)
            .font(.system(size: 14))
            .foregroundStyle(Theme.text)
            .focused($isFocused)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(Theme.raised, in: .rect(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8).strokeBorder(isFocused ? Theme.secondaryText : Theme.border)
            }
    }
}
