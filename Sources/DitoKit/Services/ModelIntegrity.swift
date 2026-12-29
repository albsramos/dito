import CryptoKit
import Foundation

/// Compares a model's files with their known hashes.
enum ModelIntegrity {
    /// False if a file is missing or different, or if there's one in a model that shouldn't be.
    static func isIntact(_ folder: URL, files: [String: String]) throws -> Bool {
        for (path, hash) in files {
            let file = folder.appending(path: path)
            guard FileManager.default.fileExists(atPath: file.path), try sha256(of: file) == hash else { return false }
        }
        // CtcHead is optional, so FluidAudio would load one if somebody added it.
        guard !FileManager.default.fileExists(atPath: folder.appending(path: "CtcHead.mlmodelc").path) else { return false }
        let bundles = Set(files.keys.compactMap { $0.contains("/") ? $0.split(separator: "/").first.map(String.init) : nil })
        return try bundles.allSatisfy { bundle in
            try FileManager.default.subpathsOfDirectory(atPath: folder.appending(path: bundle).path).allSatisfy { path in
                let isFinderFile = path.hasSuffix(".DS_Store")
                return isFinderFile || files["\(bundle)/\(path)"] != nil || isDirectory(folder.appending(path: "\(bundle)/\(path)"))
            }
        }
    }

    private static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
    }

    private static func sha256(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hasher = SHA256()
        // In pieces, because one file can be 600 MB.
        while try autoreleasepool(invoking: {
            guard let piece = try handle.read(upToCount: 4 << 20), !piece.isEmpty else { return false }
            hasher.update(data: piece)
            return true
        }) {}
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
