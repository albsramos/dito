import Foundation
import Observation

/// Everything you've dictated, newest first, in one JSON file on this Mac.
@MainActor
@Observable
public final class HistoryStore {
    public private(set) var items: [HistoryItem] = []
    /// The last deleted item, kept for a few seconds so it can be brought back.
    public private(set) var lastRemoved: HistoryItem?
    public private(set) var isSaveFailing = false
    /// When this is off, new dictations aren't saved anywhere.
    public private(set) var isKept: Bool
    public private(set) var lifetime: HistoryLifetime

    @ObservationIgnored private let file: URL
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var forget: Task<Void, Never>?

    public init(file: URL = HistoryStore.defaultFile, defaults: UserDefaults = .standard) {
        self.file = file
        self.defaults = defaults
        isKept = !defaults.bool(forKey: "isHistoryOff")
        lifetime = defaults.string(forKey: "historyLifetime").flatMap(HistoryLifetime.init) ?? .forever
        load()
    }

    public nonisolated static var defaultFile: URL {
        URL.applicationSupportDirectory.appending(path: "Dito/history.json")
    }

    public func matching(_ query: String) -> [HistoryItem] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty ? items : items.filter { $0.text.localizedStandardContains(query) }
    }

    /// Does nothing when history is off.
    public func add(_ text: String, mode: DictationMode, voice: [Int]? = nil) {
        guard isKept else { return }
        items.insert(HistoryItem(text: text, mode: mode, voice: voice), at: 0)
        save()
    }

    public func keep(_ isKept: Bool) {
        self.isKept = isKept
        defaults.set(!isKept, forKey: "isHistoryOff")
    }

    public func choose(_ lifetime: HistoryLifetime) {
        self.lifetime = lifetime
        defaults.set(lifetime.rawValue, forKey: "historyLifetime")
        removeExpired()
    }

    public func expired(after lifetime: HistoryLifetime, now: Date = Date()) -> [HistoryItem] {
        guard let duration = lifetime.duration else { return [] }
        return items.filter { !$0.isPinned && now.timeIntervalSince($0.createdAt) > duration }
    }

    public func removeExpired(now: Date = Date()) {
        let old = Set(expired(after: lifetime, now: now).map(\.id))
        guard !old.isEmpty else { return }
        items.removeAll { old.contains($0.id) }
        save()
    }

    /// Every note, pinned ones too, and any file kept because it couldn't be read.
    public func removeAll() throws {
        forget?.cancel()
        lastRemoved = nil
        let files = FileManager.default
        let folder = file.deletingLastPathComponent()
        if files.fileExists(atPath: folder.path) {
            let prefix = file.deletingPathExtension().lastPathComponent + "."
            for name in try files.contentsOfDirectory(atPath: folder.path) where name.hasPrefix(prefix) {
                try files.removeItem(at: folder.appending(path: name))
            }
        }
        items = []
        isSaveFailing = false
    }

    public func togglePin(_ id: HistoryItem.ID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].isPinned.toggle()
        save()
    }

    public func remove(_ id: HistoryItem.ID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        lastRemoved = items.remove(at: index)
        save()
        forget?.cancel()
        forget = Task { [weak self] in
            try? await Task.sleep(for: .seconds(6))
            if !Task.isCancelled { self?.lastRemoved = nil }
        }
    }

    public func undoRemove() {
        guard let item = lastRemoved else { return }
        forget?.cancel()
        lastRemoved = nil
        items.append(item)
        items.sort { $0.createdAt > $1.createdAt }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: file) else { return }
        do {
            items = try JSONDecoder().decode([HistoryItem].self, from: data)
        } catch {
            // Keep an unreadable file instead of writing over it.
            let aside = file.deletingPathExtension().appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: file, to: aside)
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(items).write(to: file, options: .atomic)
            // Only you can read it.
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
            isSaveFailing = false
        } catch {
            isSaveFailing = true
        }
    }
}
