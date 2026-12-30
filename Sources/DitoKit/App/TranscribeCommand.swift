#if os(macOS)
import Foundation

/// `Dito --transcribe file.wav [--model redux]`: the real speech path without the interface. CI uses it.
public enum TranscribeCommand {
    public static func run(arguments: [String]) async -> Int32 {
        func value(after flag: String) -> String? {
            arguments.firstIndex(of: flag).flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
        }
        guard let path = value(after: "--transcribe") else {
            print("Usage: Dito --transcribe <audio file> [--model \(SpeechModel.allCases.map(\.rawValue).joined(separator: "|"))]")
            return 2
        }
        let name = value(after: "--model") ?? SpeechModel.parakeetRedux.rawValue
        guard let model = SpeechModel(rawValue: name) else {
            print("Unknown model: \(name)")
            return 2
        }
        do {
            let models = SpeechModelManager()
            if !models.isInstalled(model) {
                guard !model.isOnline else { throw GroqProblem.noKey }
                try await models.download(model) { _ in }
            }
            let samples = try SampleConverter.samples(fromFile: URL(filePath: path))
            let service = SpeechRouter()
            print(try await service.transcribe(samples, with: model))
            return 0
        } catch {
            print("Failed: \(error)")
            return 1
        }
    }
}
#endif
