#if os(iOS)
import Foundation

/// Keeps history and speech models out of iCloud and computer backups, so they stay on this iPhone.
enum PhoneBackup {
    static func exclude() {
        for name in ["Dito", "FluidAudio"] {
            var folder = URL.applicationSupportDirectory.appending(path: name)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? folder.setResourceValues(values)
        }
    }
}
#endif
