import AppKit
import SwiftUI
import Testing
@testable import DitoKit

/// Draws each screen to a PNG when DITO_SNAPSHOTS names a folder, so changes can be looked at.
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["DITO_SNAPSHOTS"] != nil), .serialized)
struct SnapshotTests {
    @Test func screens() async throws {
        let history = try makeHistory()
        let models = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        let dictation = DictationStore(
            recorder: FakeRecorder(), transcriber: FakeTranscriber(.success(Self.speech)), inserter: FakeInserter(),
            models: models, history: history, timing: .init(wake: .milliseconds(50), preview: .milliseconds(50), message: .seconds(1)))
        let uninstall = UninstallStore(remover: FakeRemover(), models: models, history: history)
        let permissions = PermissionStore(manager: FakePermissions(statuses: [.accessibility: .denied]))

        for scheme in [ColorScheme.light, .dark] {
            try await save(
                ModelPicker(store: models, isOpen: true).padding(16).background(Theme.background), "models-\(scheme)",
                size: CGSize(width: 560, height: 480), scheme: scheme)
            try await save(
                ModelPicker(store: models, isOpen: true).padding(16).background(Theme.background), "models-scrolled-\(scheme)",
                size: CGSize(width: 560, height: 480), scheme: scheme, scrolledTo: 90)
            let state = MainViewState(defaults: temporaryDefaults())
            state.choose(scheme)
            let updates = UpdateStore(checker: FakeUpdateChecker(newest: .success(AppVersion("0.4.0"))), current: AppVersion("0.3.0")!)
            let shortcuts = ShortcutStore(defaults: temporaryDefaults())
            let view = MainView(
                state: state, dictation: dictation, models: models, history: history, shortcuts: shortcuts, updates: updates,
                uninstall: uninstall, permissions: permissions) { _ in }
            let size = CGSize(width: 760, height: 560)
            try await save(view, "history-\(scheme)", size: size, scheme: scheme)
            try await save(view, "history-wide-\(scheme)", size: CGSize(width: 1720, height: 720), scheme: scheme)
            let ranged = HistoryView(store: history, startHint: "", range: DayRange(12 + 40.0 / 60, 16 + 10.0 / 60)) { _ in }
            try await save(
                ranged.background(Theme.background), "history-range-\(scheme)", size: CGSize(width: 760, height: 560),
                scheme: scheme)
            try await save(
                ranged.background(Theme.background), "history-range-wide-\(scheme)", size: CGSize(width: 1720, height: 720),
                scheme: scheme)
            let search = HistoryView(store: history, startHint: "", query: "the") { _ in }
            try await save(search.background(Theme.background), "search-\(scheme)", size: CGSize(width: 572, height: 560), scheme: scheme)
            await dictation.start(inWindow: true)
            try await save(view, "history-talking-\(scheme)", size: size, scheme: scheme)
            dictation.cancel()
            state.page = .settings
            try await save(view, "settings-\(scheme)", size: size, scheme: scheme)
            try await save(view, "settings-all-\(scheme)", size: CGSize(width: 760, height: 1060), scheme: scheme)
            await updates.check()
            try await save(view, "settings-update-\(scheme)", size: size, scheme: scheme)
            updates.forget()
            try await save(view, "settings-wide-\(scheme)", size: CGSize(width: 1720, height: 900), scheme: scheme)
            try await save(view, "settings-small-\(scheme)", size: CGSize(width: 480, height: 720), scheme: scheme)
            state.page = .history
            try await save(view, "history-small-\(scheme)", size: CGSize(width: 480, height: 560), scheme: scheme)
            state.resizeSidebar(to: 170)
            try await save(view, "history-panel-\(scheme)", size: size, scheme: scheme)
            state.toggleSidebar()
            try await save(view, "history-folded-\(scheme)", size: size, scheme: scheme, scrolledTo: 74)
        }
        let fresh = ModelStore(manager: FakeModelManager(), defaults: temporaryDefaults())
        try await save(WelcomeView(store: fresh).background(Theme.background), "welcome", size: CGSize(width: 760, height: 560), scheme: .light)
        for (name, step) in [("welcome-downloading", ModelDownload.downloading(0.42)), ("welcome-preparing", .preparing)] {
            let store = ModelStore(manager: FakeModelManager(steps: [step], duration: .seconds(3)), defaults: temporaryDefaults())
            let download = Task { await store.download(.parakeetV2) }
            try await save(WelcomeView(store: store).background(Theme.background), name, size: CGSize(width: 760, height: 560), scheme: .light)
            await download.value
        }
    }

    @Test func groq() async throws {
        let models = ModelStore(manager: FakeModelManager(installed: Set(SpeechModel.online)), defaults: temporaryDefaults())
        models.setWords("TypeScript, React, useEffect, Next.js, pnpm, PostgreSQL, pgx, Docker, Kubernetes, FastAPI, Claude Code")
        let history = HistoryStore(file: temporaryFile(), defaults: temporaryDefaults())
        let settings = SettingsView(
            store: models, shortcuts: ShortcutStore(defaults: temporaryDefaults()),
            updates: UpdateStore(checker: FakeUpdateChecker(), current: AppVersion("0.4.0")!), history: history,
            uninstall: UninstallStore(remover: FakeRemover(), models: models, history: history),
            permissions: PermissionStore(manager: FakePermissions()))
        try await save(settings.background(Theme.background), "groq-settings", size: CGSize(width: 560, height: 700), scheme: .dark)
        try await save(
            ModelPicker(store: models, isOpen: true).padding(16).background(Theme.background), "groq-models",
            size: CGSize(width: 560, height: 480), scheme: .dark, scrolledTo: 90)
        try await save(
            GroqKeyForm(store: models, model: .groqTurbo, action: "Check and use").padding(16).background(Theme.background), "groq-key",
            size: CGSize(width: 480, height: 130), scheme: .dark)
        let dictation = DictationStore(
            recorder: FakeRecorder(), transcriber: FakeTranscriber(.failure(GroqProblem.unreachable)), inserter: FakeInserter(),
            models: models, history: history)
        await dictation.start()
        await dictation.finish()
        let layout = NotchLayout(notch: CGSize(width: 200, height: 34), hasNotch: true)
        try await save(
            NotchView(store: dictation, layout: layout).background(.gray), "groq-failed", size: layout.windowSize, scheme: .dark)
    }

    /// A day with notes from morning to evening, a pinned one, and one from two days ago.
    private func makeHistory() throws -> HistoryStore {
        let today = Calendar.current.startOfDay(for: Date())
        func note(_ hour: Double, _ text: String, isPinned: Bool = false, voice: [Int]? = nil) -> HistoryItem {
            HistoryItem(text: text, createdAt: today.addingTimeInterval(hour * 3600), isPinned: isPinned, voice: voice)
        }
        let items = [
            note(18.4, "Buy oat milk, coffee and something green."),
            note(16.2, "Move the review to Thursday, I need one more day for the prototype.", voice: [20, 80, 60, 30, 90, 70, 40, 85, 20]),
            note(14.3, "Call the dentist.", isPinned: true, voice: [10, 90, 30]),
            note(11.7, Array(repeating: Self.speech, count: 5).joined(separator: ". ")),
            note(10.1, "Ideas for the talk: start with the demo, not the slides. Then show what broke, and why."),
            note(8.4, "Running ten minutes late, start without me.", voice: [60, 40, 90, 50, 20]),
            note(-38, "Thank the team for the quick turnaround."),
        ]
        let file = temporaryFile()
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(items).write(to: file)
        return HistoryStore(file: file, defaults: temporaryDefaults())
    }

    private static let speech = """
        okay so next can you look at the export, because the file names are wrong when there are two presets with the \
        same name, and while you're there check that the progress window closes by itself, then send me a short note \
        about what changed so I can tell the others before the end of the day
        """

    @Test func notch() async throws {
        let layout = NotchLayout(notch: CGSize(width: 200, height: 34), hasNotch: true)
        let store = DictationStore(
            recorder: FakeRecorder(), transcriber: FakeTranscriber(.success(Self.speech)),
            inserter: FakeInserter(),
            models: ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults()),
            history: HistoryStore(file: temporaryFile(), defaults: temporaryDefaults()),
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
        store.pause()
        try await Task.sleep(for: .milliseconds(900))
        try capture(window, "notch-4-paused")
        store.resume()
        let finish = Task { await store.finish() }
        try await Task.sleep(for: .milliseconds(1000))
        try capture(window, "notch-5-done")
        await finish.value
    }

    /// Films what used to jump: opening the model list, and the answer about updates.
    @Test func settingsMove() async throws {
        let history = HistoryStore(file: temporaryFile(), defaults: temporaryDefaults())
        let models = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        let updates = UpdateStore(checker: FakeUpdateChecker(newest: .success(AppVersion("0.4.0"))), current: AppVersion("0.4.0")!)
        let view = SettingsView(
            store: models, shortcuts: ShortcutStore(defaults: temporaryDefaults()), updates: updates, history: history,
            uninstall: UninstallStore(remover: FakeRemover(), models: models, history: history),
            permissions: PermissionStore(manager: FakePermissions(statuses: [.accessibility: .allowed, .microphone: .allowed])))
        print("move: the Mac reduces motion: \(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)")
        // Test Macs may reduce motion, and then Dito rightly skips what this films.
        let moving = view.background(Theme.background).environment(\._accessibilityReduceMotion, false)
        let window = makeWindow(moving, size: CGSize(width: 560, height: 960), scheme: .dark)
        try await Task.sleep(for: .milliseconds(500))
        try capture(window, "move-1")
        await updates.check()
        try await Task.sleep(for: .milliseconds(600))
        try capture(window, "move-2-latest")
        click(window, at: CGPoint(x: 300, y: 130))
        let start = ContinuousClock.now
        for step in 3...8 {
            try await Task.sleep(for: .milliseconds(25))
            print("move-\(step) after \(start.duration(to: .now))")
            try capture(window, "move-\(step)")
        }
        try await Task.sleep(for: .milliseconds(600))
        try capture(window, "move-9-open")
        window.orderOut(nil)
    }

    /// `point` is measured from the top left.
    private func click(_ window: NSWindow, at point: CGPoint) {
        let place = CGPoint(x: point.x, y: window.frame.height - point.y)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            guard let event = NSEvent.mouseEvent(
                with: type, location: place, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) else { continue }
            window.sendEvent(event)
        }
    }

    private func scroll(_ view: NSView?, to offset: Double) {
        guard let view else { return }
        if let list = view as? NSScrollView {
            list.contentView.scroll(to: CGPoint(x: 0, y: offset))
            list.reflectScrolledClipView(list.contentView)
        }
        view.subviews.forEach { scroll($0, to: offset) }
    }

    private func save(
        _ view: some View, _ name: String, size: CGSize, scheme: ColorScheme, scrolledTo offset: Double? = nil
    ) async throws {
        let window = makeWindow(view.background(Theme.background), size: size, scheme: scheme)
        try await Task.sleep(for: .milliseconds(400))
        if let offset {
            scroll(window.contentView, to: offset)
            try await Task.sleep(for: .milliseconds(300))
        }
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
