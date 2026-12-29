import Foundation

/// Reads the newest release of Dito from GitHub. Sends nothing about you or your Mac.
struct GitHubReleases: UpdateChecking {
    private static let latest = URL(string: "https://api.github.com/repos/albsramos/dito/releases/latest")!

    func newestVersion() async throws -> AppVersion? {
        // Ephemeral, so no cookies or cache are kept.
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: URLRequest(url: Self.latest, timeoutInterval: 15))
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: return try Self.version(in: data)
        case 404: return nil
        default: throw URLError(.badServerResponse)
        }
    }

    /// Nil while a release is still waiting for its app to be built.
    static func version(in data: Data) throws -> AppVersion? {
        let release = try JSONDecoder().decode(Release.self, from: data)
        guard release.assets.contains(where: { $0.name == "Dito.dmg" }) else { return nil }
        return AppVersion(release.tag_name)
    }

    private struct Release: Decodable {
        struct Asset: Decodable { let name: String }
        let tag_name: String
        let assets: [Asset]
    }
}
