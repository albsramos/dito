import Foundation
import Testing
@testable import DitoKit

@MainActor
struct UpdateStoreTests {
    private func store(_ newest: Result<AppVersion?, URLError>) throws -> UpdateStore {
        UpdateStore(checker: FakeUpdateChecker(newest: newest), current: try #require(AppVersion("0.9.0")))
    }

    @Test func offersANewerVersion() async throws {
        let newer = try #require(AppVersion("v0.10.0"))
        let store = try store(.success(newer))
        #expect(store.state == .idle)
        await store.check()
        #expect(store.state == .available(newer))
        #expect(newer.title == "0.10.0")
    }

    @Test(arguments: ["0.9.0", "0.8.9", nil]) func saysWhenThereIsNothingNewer(_ version: String?) async throws {
        let store = try store(.success(version.flatMap(AppVersion.init)))
        await store.check()
        #expect(store.state == .upToDate)
    }

    @Test func canTryAgainAfterBeingOffline() async throws {
        let store = try store(.failure(URLError(.notConnectedToInternet)))
        await store.check()
        #expect(store.state == .failed)
        store.forget()
        #expect(store.state == .idle)
    }

    @Test func readsReleasesFromGitHub() throws {
        let ready = Data(#"{"tag_name": "v0.2.0", "assets": [{"name": "Dito.zip"}]}"#.utf8)
        #expect(try GitHubReleases.version(in: ready) == AppVersion("0.2.0"))
        let isStillBuilding = Data(#"{"tag_name": "v0.2.0", "assets": []}"#.utf8)
        #expect(try GitHubReleases.version(in: isStillBuilding) == nil)
    }

    @Test(arguments: ["", "v1", "1.2", "1.2.x", "1..2.3"]) func refusesOddVersions(_ text: String) {
        #expect(AppVersion(text) == nil)
    }
}
