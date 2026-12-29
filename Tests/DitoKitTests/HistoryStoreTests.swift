import Foundation
import Testing
@testable import DitoKit

@MainActor
struct HistoryStoreTests {
    @Test func keepsItemsBetweenLaunches() {
        let file = temporaryFile()
        let store = HistoryStore(file: file)
        store.add("first", mode: .dictate)
        store.add("second", mode: .note)
        store.togglePin(store.items[1].id)

        let reopened = HistoryStore(file: file)
        #expect(reopened.items.map(\.text) == ["second", "first"])
        #expect(reopened.items.map(\.isPinned) == [false, true])
    }

    @Test func undoPutsTheItemBackWhereItWas() {
        let store = HistoryStore(file: temporaryFile())
        for text in ["a", "b", "c"] { store.add(text, mode: .dictate) }
        store.remove(store.items[1].id)
        #expect(store.items.map(\.text) == ["c", "a"])
        store.undoRemove()
        #expect(store.items.map(\.text) == ["c", "b", "a"])
        #expect(store.lastRemoved == nil)
    }

    @Test func searchIgnoresCaseAndAccents() {
        let store = HistoryStore(file: temporaryFile())
        store.add("Pão de queijo", mode: .note)
        store.add("Something else", mode: .note)
        #expect(store.matching("pao").map(\.text) == ["Pão de queijo"])
        #expect(store.matching("  ").count == 2)
    }

    @Test func unreadableFileIsKeptNotOverwritten() throws {
        let file = temporaryFile()
        let folder = file.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: file)

        let store = HistoryStore(file: file)
        store.add("new", mode: .dictate)
        let kept = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.contains("unreadable") }
        #expect(kept.count == 1)
    }

    @Test func onlyTheOwnerCanReadTheFile() throws {
        let file = temporaryFile()
        HistoryStore(file: file).add("private", mode: .dictate)
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
        #expect(attributes[.posixPermissions] as? Int == 0o600)
    }
}
