import Foundation

/// A server of your own, or a company Dito doesn't list, that answers like OpenAI's transcription service.
public struct CustomEndpoint: Codable, Equatable, Sendable {
    /// Up to and including the version, such as `https://speech.example.com/v1`.
    public let address: URL
    public let model: String

    public var onlineModel: OnlineModel { .custom(named: model) }
    public var host: String { address.host() ?? address.absoluteString }

    public enum Problem: LocalizedError, Equatable {
        case address, notEncrypted, model

        public var errorDescription: String? {
            switch self {
            case .address: "Enter the whole address, such as https://speech.example.com/v1."
            case .notEncrypted: "Use an address that starts with https. Only servers on your own network can go without."
            case .model: "Enter the model's name, as your server calls it."
            }
        }
    }

    /// Accepts the address with or without the part that says what to do there.
    public init(address text: String, model: String) throws {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for ending in ["/", "/audio/transcriptions", "/"] where text.hasSuffix(ending) { text.removeLast(ending.count) }
        // A key inside the address would be saved in the settings, outside the Keychain.
        guard let parts = URLComponents(string: text), let host = parts.host, !host.isEmpty, let url = parts.url,
              let scheme = parts.scheme?.lowercased(), ["http", "https"].contains(scheme),
              parts.user == nil, parts.password == nil, parts.query == nil, parts.fragment == nil
        else { throw Problem.address }
        guard scheme == "https" || Self.isNearby(host) else { throw Problem.notEncrypted }
        let model = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !model.isEmpty else { throw Problem.model }
        self.address = url
        self.model = model
    }

    /// This Mac, or one with a name that only works on the local network.
    private static func isNearby(_ host: String) -> Bool {
        let host = host.lowercased()
        return ["localhost", "127.0.0.1", "::1", "[::1]"].contains(host) || host.hasSuffix(".local")
    }
}
