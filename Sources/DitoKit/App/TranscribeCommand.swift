#if os(macOS)
import Foundation

/// `Dito --transcribe file.wav [--model redux]`: the real speech path without the interface. CI uses it.
public enum TranscribeCommand {
    public static func run(arguments: [String]) async -> Int32 {
        func value(after flag: String) -> String? {
            arguments.firstIndex(of: flag).flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
        }
        guard let path = value(after: "--transcribe") else {
            let names = SpeechModel.allCases.map(\.rawValue) + Provider.allCases.flatMap(\.models).map(\.id)
            print("Usage: Dito --transcribe <audio file> [--model \(names.joined(separator: "|"))]")
            return 2
        }
        let name = value(after: "--model") ?? SpeechModel.parakeetRedux.rawValue
        guard let model = SpeechChoice(id: name) else {
            print("Unknown model: \(name)")
            return 2
        }
        do {
            let models = FluidModelManager()
            if let local = model.local, !models.isInstalled(local) { try await models.download(local) { _ in } }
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
