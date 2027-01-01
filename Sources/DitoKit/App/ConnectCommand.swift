#if os(macOS)
import Foundation

/// `Dito --connect groq < file`: checks a key, saves it in the Keychain and uses that provider. The key is read from the input,
/// because other programs can see a command's arguments.
public enum ConnectCommand {
    @MainActor public static func run(arguments: [String]) async -> Int32 {
        let name = arguments.firstIndex(of: "--connect").flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
        guard let provider = name.flatMap(Provider.init), let model = provider.models.first else {
            let names = Provider.allCases.filter { $0 != .custom }.map(\.rawValue).joined(separator: "|")
            print("Usage: Dito --connect \(names) < <file with the key>")
            return 2
        }
        let models = ModelStore(manager: FluidModelManager(), providers: ProviderManager(keys: ProviderKeychain()))
        guard await models.connect(provider, key: readLine() ?? "") else {
            print(models.connectProblem ?? "No key given")
            return 1
        }
        models.use(.online(model))
        print("\(provider.title) is ready")
        return 0
    }
}
#endif
