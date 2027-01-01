import Foundation

/// Connects providers: keys go to where `keys` keeps them, and your own server's address to the settings.
struct ProviderManager: ProviderManaging {
    private static let endpointName = "customEndpoint"

    private let keys: any KeyKeeping
    private let service: OnlineSpeechService
    // UserDefaults is safe to use from anywhere, though it isn't marked so.
    nonisolated(unsafe) private let defaults: UserDefaults

    init(keys: any KeyKeeping, defaults: UserDefaults = .standard, send: OnlineSpeechService.Send? = nil) {
        self.keys = keys
        self.defaults = defaults
        service = OnlineSpeechService(keys: keys, send: send)
    }

    var endpoint: CustomEndpoint? {
        defaults.data(forKey: Self.endpointName).flatMap { try? JSONDecoder().decode(CustomEndpoint.self, from: $0) }
    }

    func isConnected(_ provider: Provider) -> Bool { provider == .custom ? endpoint != nil : keys.isSaved(provider) }

    func connect(_ provider: Provider, key: String, endpoint new: CustomEndpoint?) async throws {
        try await service.check(key.isEmpty ? nil : key, for: provider, endpoint: new)
        if provider == .custom {
            // First, so the old key can never go to the new address.
            defaults.removeObject(forKey: Self.endpointName)
        }
        if key.isEmpty { try keys.remove(provider) } else { try keys.save(key, for: provider) }
        if provider == .custom { defaults.set(try JSONEncoder().encode(new), forKey: Self.endpointName) }
    }

    func disconnect(_ provider: Provider) throws {
        try keys.remove(provider)
        if provider == .custom { defaults.removeObject(forKey: Self.endpointName) }
    }
}
