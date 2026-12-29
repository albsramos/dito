import Foundation
import Testing
@testable import DitoKit

@MainActor
struct HistorySettingsTests {
    private let file = temporaryFile()
    private let defaults = temporaryDefaults()

    private func write(_ items: [HistoryItem]) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(items).write(to: file)
    }

    @Test func isKeptUntilYouTurnItOff() {
        let store = HistoryStore(file: file, defaults: defaults)
        #expect(store.isKept)
        store.add("kept", mode: .dictate)
        store.keep(false)
        store.add("not kept", mode: .dictate)
        #expect(store.items.map(\.text) == ["kept"])
        #expect(!HistoryStore(file: file, defaults: defaults).isKept)
    }

    @Test func oldNotesAreDeletedButPinnedOnesStay() throws {
        let old = Date(timeIntervalSinceNow: -8 * 86_400)
        try write([
            HistoryItem(text: "new", mode: .note),
            HistoryItem(text: "old", createdAt: old, mode: .note),
            HistoryItem(text: "old and pinned", createdAt: old, mode: .note, isPinned: true),
        ])
        let store = HistoryStore(file: file, defaults: defaults)
        store.removeExpired()
        #expect(store.items.count == 3)
        #expect(store.expired(after: .month).isEmpty)
        store.choose(.week)
        #expect(store.items.map(\.text) == ["new", "old and pinned"])
        let reopened = HistoryStore(file: file, defaults: defaults)
        #expect(reopened.lifetime == .week)
        #expect(reopened.items.count == 2)
    }

    @Test func deletingEverythingLeavesNoFiles() throws {
        try write([])
        try Data("not json".utf8).write(to: file)
        let store = HistoryStore(file: file, defaults: defaults)
        store.add("secret", mode: .note)
        store.remove(store.items[0].id)
        store.add("another", mode: .note)
        try store.removeAll()
        store.undoRemove()
        #expect(store.items.isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: file.deletingLastPathComponent().path).isEmpty)
    }
}
