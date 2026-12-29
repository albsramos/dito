#if os(macOS)
import Foundation

/// Deletes what Dito leaves on this Mac, then the app itself.
public struct AppRemover: AppRemoving {
    public init() {}

    public func removeSettings() {
        let files = FileManager.default
        try? files.removeItem(at: URL.applicationSupportDirectory.appending(path: "Dito"))
        // rmdir only removes empty folders, so another app's speech models stay.
        for folder in ["FluidAudio/Models", "FluidAudio"] {
            rmdir(URL.applicationSupportDirectory.appending(path: folder).path)
        }
        guard let id = Bundle.main.bundleIdentifier else { return }
        for path in ["Caches/\(id)", "HTTPStorages/\(id)", "Saved Application State/\(id).savedState"] {
            try? files.removeItem(at: URL.libraryDirectory.appending(path: path))
        }
        UserDefaults.standard.removePersistentDomain(forName: id)
    }

    public func moveToTrash() -> Bool {
        let app = Bundle.main.bundleURL
        guard app.pathExtension == "app" else { return false }
        return (try? FileManager.default.trashItem(at: app, resultingItemURL: nil)) != nil
    }
}
#endif
