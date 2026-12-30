import Testing
@testable import DitoKit

@MainActor
struct ShortcutStoreTests {
    private let controlD = Shortcut(keyCode: 2, keyName: "D", modifiers: [.control, .shift])

    @Test func startsWithOptionSpace() {
        let shortcut = ShortcutStore(defaults: temporaryDefaults()).shortcut
        #expect(shortcut.title == "Option + Space")
        #expect(shortcut.keys == ["⌥", "Space"])
    }

    @Test func remembersANewShortcut() {
        let defaults = temporaryDefaults()
        let store = ShortcutStore(defaults: defaults)
        store.register = { _ in true }
        store.beginRecording()
        store.record(controlD)
        #expect(!store.isRecording)
        #expect(ShortcutStore(defaults: defaults).shortcut.title == "Control + Shift + D")
    }

    @Test func refusesKeysYouNeedForTyping() {
        let store = ShortcutStore(defaults: temporaryDefaults())
        store.beginRecording()
        store.record(Shortcut(keyCode: 2, keyName: "D", modifiers: .shift))
        #expect(store.isRecording)
        #expect(store.problem != nil)
        #expect(store.shortcut == .optionSpace)
    }

    @Test func keepsTheOldShortcutIfTheNewOneIsTaken() {
        let store = ShortcutStore(defaults: temporaryDefaults())
        var registered: [Shortcut] = []
        store.register = { shortcut in
            registered.append(shortcut)
            return shortcut == .optionSpace
        }
        store.beginRecording()
        store.record(controlD)
        #expect(store.shortcut == .optionSpace)
        #expect(registered == [controlD, .optionSpace])
        #expect(store.problem?.contains("Control + Shift + D") == true)
    }

    @Test func theGlobeKeyWorksAloneAndIsRemembered() {
        let defaults = temporaryDefaults()
        let store = ShortcutStore(defaults: defaults)
        store.beginRecording()
        store.record(.globe)
        #expect(!store.isRecording)
        #expect(ShortcutStore(defaults: defaults).shortcut == .globe)
        store.advice = { $0 == .globe ? "Allow it" : nil }
        #expect(store.caption == "Allow it")
    }

    @Test func onlyAShortPressOfFnByItselfCounts() {
        func isPress(keys: UInt32 = 0, seconds: Double = 0.1, isAlone: Bool = true) -> Bool {
            var press = GlobePress()
            _ = press.change(isDown: true, isAlone: true, keys: 7, at: 1)
            if !isAlone { _ = press.change(isDown: true, isAlone: false, keys: 7, at: 1.01) }
            return press.change(isDown: false, isAlone: true, keys: 7 + keys, at: 1 + seconds)
        }
        #expect(isPress())
        #expect(!isPress(keys: 1))
        #expect(!isPress(seconds: 2))
        #expect(!isPress(isAlone: false))
    }

    @Test func functionKeysWorkAlone() {
        #expect(Shortcut(keyCode: 96, keyName: "F5", modifiers: []).isUsable)
        #expect(!Shortcut(keyCode: 3, keyName: "F", modifiers: []).isUsable)
    }
}
