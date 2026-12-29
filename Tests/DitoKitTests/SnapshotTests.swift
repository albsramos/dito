import AppKit
import SwiftUI
import Testing
@testable import DitoKit

/// Draws each screen to a PNG when DITO_SNAPSHOTS names a folder, so changes can be looked at.
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["DITO_SNAPSHOTS"] != nil), .serialized)
struct SnapshotTests {
    @Test func screens() async throws {
        let history = HistoryStore(file: temporaryFile())
        history.add("can you rename this function and update the tests that call it", mode: .dictate)
        history.add("Ask IT whether offline tools need a review.", mode: .note)
        history.add("Standup: export is fixed, presets are next, no blockers.", mode: .dictate)
        history.togglePin(history.items[0].id)
        let models = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())

        for scheme in [ColorScheme.light, .dark] {
            let state = MainViewState(defaults: temporaryDefaults())
            state.choose(scheme)
            let view = MainView(state: state, models: models, history: history, shortcuts: ShortcutStore(defaults: temporaryDefaults())) { _ in }
            let size = CGSize(width: 760, height: 560)
            try await save(view, "history-\(scheme)", size: size, scheme: scheme)
            state.page = .settings
            try await save(view, "settings-\(scheme)", size: size, scheme: scheme)
        }
        let fresh = ModelStore(manager: FakeModelManager(), defaults: temporaryDefaults())
        try await save(WelcomeView(store: fresh).background(Theme.background), "welcome", size: CGSize(width: 760, height: 560), scheme: .light)
    }

    @Test func notch() async throws {
        let layout = NotchLayout(notch: CGSize(width: 200, height: 34), hasNotch: true)
        let store = DictationStore(
            recorder: FakeRecorder(), transcriber: FakeTranscriber(.success("okay so next can you look at the export")),
            inserter: FakeInserter(),
            models: ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults()),
            history: HistoryStore(file: temporaryFile()),
            timing: .init(wake: .milliseconds(600), preview: .milliseconds(100), message: .seconds(2)))
        let window = makeWindow(NotchView(store: store, layout: layout).background(.gray), size: layout.windowSize, scheme: .dark)
        let start = Task { await store.start() }
        try await Task.sleep(for: .milliseconds(450))
        try capture(window, "notch-1-waking")
        await start.value
        try await Task.sleep(for: .milliseconds(180))
        try capture(window, "notch-2-opening")
        try await Task.sleep(for: .milliseconds(1200))
        try capture(window, "notch-3-listening")
        let finish = Task { await store.finish() }
        try await Task.sleep(for: .milliseconds(1000))
        try capture(window, "notch-4-done")
        await finish.value
    }

    private func save(_ view: some View, _ name: String, size: CGSize, scheme: ColorScheme) async throws {
        let window = makeWindow(view, size: size, scheme: scheme)
        try await Task.sleep(for: .milliseconds(400))
        try capture(window, name)
        window.orderOut(nil)
    }

    private func makeWindow(_ view: some View, size: CGSize, scheme: ColorScheme) -> NSWindow {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        window.contentView = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        window.orderFrontRegardless()
        return window
    }

    private func capture(_ window: NSWindow, _ name: String) throws {
        let view = try #require(window.contentView)
        view.layoutSubtreeIfNeeded()
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let folder = URL(filePath: ProcessInfo.processInfo.environment["DITO_SNAPSHOTS"]!)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try #require(bitmap.representation(using: .png, properties: [:])).write(to: folder.appending(path: "\(name).png"))
    }
}
