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
            for page in MainViewState.SettingsPage.allCases {
                state.open(page)
                try await save(view, "settings-\(page)-\(scheme)", size: size, scheme: scheme)
            }
            await updates.check()
            try await save(view, "settings-update-\(scheme)", size: size, scheme: scheme)
            updates.forget()
            try await save(view, "settings-general-all-\(scheme)", size: CGSize(width: 900, height: 860), scheme: scheme)
            state.page = .history
            try await save(view, "history-small-\(scheme)", size: CGSize(width: 480, height: 560), scheme: scheme)
            state.resizeSidebar(to: 170)
            try await save(view, "history-panel-\(scheme)", size: size, scheme: scheme)
            state.toggleSidebar()
            try await save(view, "history-folded-\(scheme)", size: size, scheme: scheme, scrolledTo: 74)
        }
    }

    @Test func welcome() async throws {
        for scheme in [ColorScheme.light, .dark] {
            let fresh = ModelStore(manager: FakeModelManager(), providers: FakeProviders(), defaults: temporaryDefaults())
            try await save(WelcomeView(store: fresh), "welcome-\(scheme)", size: CGSize(width: 760, height: 760), scheme: scheme)
        }
        for (name, step) in [("welcome-downloading", ModelDownload.downloading(0.42)), ("welcome-preparing", .preparing)] {
            let store = ModelStore(manager: FakeModelManager(steps: [step], duration: .seconds(3)), defaults: temporaryDefaults())
            let download = Task { await store.download(.parakeetV2) }
            try await save(WelcomeView(store: store), name, size: CGSize(width: 480, height: 560), scheme: .light)
            await download.value
        }
    }

    /// The Models page in a wide, a usual and a small window, with a provider and a download.
    @Test func models() async throws {
        let manager = FakeModelManager(installed: [.parakeetV2, .parakeetRedux], steps: [.downloading(0.62)], duration: .seconds(60))
        let models = ModelStore(manager: manager, providers: FakeProviders([.groq]), defaults: temporaryDefaults())
        let download = Task { await models.download(.parakeetUltra) }
        let history = HistoryStore(file: temporaryFile(), defaults: temporaryDefaults())
        let state = MainViewState(defaults: temporaryDefaults())
        state.open(.models)
        let view = MainView(
            state: state, dictation: makeDictation(models, history, FakeTranscriber(.success(""))), models: models, history: history,
            shortcuts: ShortcutStore(defaults: temporaryDefaults()),
            updates: UpdateStore(checker: FakeUpdateChecker(), current: AppVersion("0.4.0")!),
            uninstall: UninstallStore(remover: FakeRemover(), models: models, history: history),
            permissions: PermissionStore(manager: FakePermissions())) { _ in }
        for scheme in [ColorScheme.light, .dark] {
            state.choose(scheme)
            try await save(view, "models-wide-\(scheme)", size: CGSize(width: 1240, height: 900), scheme: scheme)
        }
        try await save(view, "models-tall", size: CGSize(width: 760, height: 1300), scheme: .dark)
        models.use(.online(Provider.groq.models[0]))
        models.setFallback(true)
        models.setWords("TypeScript, React, useEffect, Next.js, pnpm, PostgreSQL, pgx, Docker, Kubernetes, FastAPI, Claude Code")
        try await save(view, "models-groq", size: CGSize(width: 1240, height: 900), scheme: .dark)
        try await save(view, "models-small", size: CGSize(width: 480, height: 720), scheme: .dark)
        for page in [MainViewState.SettingsPage.words, .privacy] {
            state.open(page)
            try await save(view, "groq-\(page)", size: CGSize(width: 760, height: 560), scheme: .dark)
        }
        models.cancelDownload(.parakeetUltra)
        await download.value
    }

    @Test func connect() async throws {
        let store = ModelStore(manager: FakeModelManager(), providers: FakeProviders([.groq]), defaults: temporaryDefaults())
        let size = CGSize(width: 460, height: 420)
        for scheme in [ColorScheme.light, .dark] {
            try await save(ConnectSheet(store: store, provider: .openAI, key: "sk-proj-0123456789"), "connect-key-\(scheme)", size: size, scheme: scheme)
            try await save(ConnectSheet(store: store, provider: .custom), "connect-custom-\(scheme)", size: CGSize(width: 460, height: 540), scheme: scheme)
            try await save(ConnectSheet(store: store, provider: .groq), "connect-done-\(scheme)", size: size, scheme: scheme)
        }
    }

    /// What the notch says when a provider doesn't answer, without and with a model on this Mac that may take over.
    @Test func fallback() async throws {
        let models = ModelStore(
            manager: FakeModelManager(installed: [.parakeetV2]), providers: FakeProviders([.groq]), defaults: temporaryDefaults())
        models.use(.online(Provider.groq.models[0]))
        let words = "Let's move the model picker review to Thursday afternoon."
        let transcriber = FakeTranscriber(.failure(OnlineProblem.unreachable(.groq)), local: .success(words))
        let dictation = makeDictation(models, HistoryStore(file: temporaryFile(), defaults: temporaryDefaults()), transcriber)
        let layout = NotchLayout(notch: CGSize(width: 200, height: 34), hasNotch: true)
        let notch = NotchView(store: dictation, layout: layout).background(.gray)
        await dictation.start()
        await dictation.finish()
        try await save(notch, "fallback-1-off", size: layout.windowSize, scheme: .dark)
        models.setFallback(true)
        let (gate, opener) = AsyncStream.makeStream(of: Void.self)
        await transcriber.holdLocal { for await _ in gate {} }
        let finish = Task { await dictation.finish() }
        try await eventually { dictation.helper != nil }
        try await save(notch, "fallback-2-finishing", size: layout.windowSize, scheme: .dark)
        opener.finish()
        try await eventually { dictation.phase != .finishing }
        try await save(notch, "fallback-3-done", size: layout.windowSize, scheme: .dark)
        await finish.value
    }

    private func makeDictation(_ models: ModelStore, _ history: HistoryStore, _ transcriber: FakeTranscriber) -> DictationStore {
        DictationStore(recorder: FakeRecorder(), transcriber: transcriber, inserter: FakeInserter(), models: models, history: history)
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
