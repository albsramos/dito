#if os(macOS)
import Foundation

/// `Dito --groq-key < file`: checks a key, saves it in the Keychain and picks Groq. It's read from the input, because other
/// programs can see a command's arguments.
public enum GroqKeyCommand {
    @MainActor public static func run() async -> Int32 {
        let models = ModelStore(manager: SpeechModelManager())
        let model = models.defaultModel.flatMap { $0.isOnline ? $0 : nil } ?? .groqTurbo
        let key = readLine() ?? ""
        await models.connect(model, key: key)
        let isDone = !key.isEmpty && models.defaultModel == model && models.errorMessage == nil
        print(isDone ? "Groq is ready" : models.errorMessage ?? "No key given")
        return isDone ? 0 : 1
    }
}
#endif
