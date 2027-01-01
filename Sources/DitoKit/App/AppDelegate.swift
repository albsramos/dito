#if os(macOS)
import AppKit
import SwiftUI

/// Wires everything together. Nothing else creates services or stores.
@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let transcriber = SpeechRouter()
    private let inserter = TextInserter()
    private let history = HistoryStore()
    private let models = ModelStore(manager: FluidModelManager(), providers: ProviderManager(keys: ProviderKeychain()))
    private let shortcuts = ShortcutStore()
    private let updates = UpdateStore(checker: GitHubReleases(), current: AppDelegate.version)
    private let permissions = PermissionStore(manager: SystemPermissions())
    private let mainState = MainViewState()
    private lazy var uninstall = UninstallStore(remover: AppRemover(), models: models, history: history)
    private lazy var dictation = DictationStore(
        recorder: MicRecorder(), transcriber: transcriber, inserter: inserter, models: models, history: history)

    private var notch: NotchWindow?
    private var window: NSWindow?
    private var statusItem: NSStatusItem?
    private var talkKey: HotKey?
    private var globeKey: GlobeKey?
    private var cancelKey: HotKey?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = Self.makeMainMenu()
        notch = NotchWindow(store: dictation)
        dictation.onPhaseChange = { [weak self] in self?.phaseChanged(to: $0) }
        dictation.onSetupNeeded = { [weak self] in self?.showWindow() }
        dictation.onMicrophoneNeeded = { [weak self] in self?.show(.privacy) }
        shortcuts.unregister = { [weak self] in self?.releaseTalkKey() }
        shortcuts.register = { [weak self] in self?.claimTalkKey($0) ?? false }
        shortcuts.advice = GlobeKey.advice
        shortcuts.activate()
        uninstall.onFinish = { [weak self] in self?.quitForGood(isInTrash: $0) }
        statusItem = makeStatusItem()
        Task { [history] in
            while !Task.isCancelled {
                history.removeExpired()
                try? await Task.sleep(for: .seconds(3600))
            }
        }
        if let model = models.defaultModel {
            // Loaded ahead of time, so the first dictation doesn't wait.
            Task { await prepare(model) }
        } else {
            showWindow()
        }
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showWindow()
        return false
    }

    public func windowWillClose(_ notification: Notification) {
        if dictation.isInWindow, dictation.phase.isActive { Task { await dictation.finish() } }
        NSApp.setActivationPolicy(.accessory)
        // Its views and pictures take more memory than the rest of Dito, so the next one is made fresh.
        // Once it has finished closing, because AppKit still uses it until then.
        Task { [weak self] in self?.releaseWindow() }
    }

    private func releaseWindow() {
        // It may have been opened again in the meantime.
        guard let window, !window.isVisible, !window.isMiniaturized else { return }
        // Frees the name that remembers its place, for the next window.
        window.setFrameAutosaveName("")
        window.contentView = nil
        self.window = nil
    }

    private func phaseChanged(to phase: DictationPhase) {
        notch?.update(for: phase)
        // Esc belongs to other apps unless there's a dictation to cancel.
        if phase.isActive {
            if cancelKey == nil { cancelKey = HotKey(.escape) { [weak self] in self?.dictation.cancel() } }
        } else {
            cancelKey?.unregister()
            cancelKey = nil
        }
    }

    private func claimTalkKey(_ shortcut: Shortcut) -> Bool {
        releaseTalkKey()
        if shortcut == .globe {
            globeKey = GlobeKey { [weak self] in self?.talk() }
            return true
        }
        talkKey = HotKey(shortcut) { [weak self] in self?.talk() }
        return talkKey != nil
    }

    private func releaseTalkKey() {
        talkKey?.unregister()
        talkKey = nil
        globeKey?.unregister()
        globeKey = nil
    }

    @objc private func talk() { Task { await dictation.toggle() } }

    @objc private func showHistory() {
        mainState.page = .history
        showWindow()
    }

    @objc private func showSettings() {
        mainState.page = .settings
        showWindow()
    }

    private func show(_ settings: MainViewState.SettingsPage) {
        mainState.open(settings)
        showWindow()
    }

    @objc private func checkForUpdates() {
        show(.general)
        Task { await updates.check() }
    }

    private func prepare(_ model: SpeechChoice) async {
        do {
            try await transcriber.prepare(model)
        } catch is DamagedModel {
            if let local = model.local { models.discard(local) }
            show(.models)
        } catch {
            // The next dictation tries again and says what went wrong.
        }
    }

    private func quitForGood(isInTrash: Bool) {
        if !isInTrash {
            let alert = NSAlert()
            alert.messageText = "Drag Dito to the Trash to finish"
            alert.informativeText = "Everything Dito saved is deleted, but it couldn't move itself. Finder will show you where it is."
            alert.runModal()
            NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
        }
        NSApp.terminate(nil)
    }

    private static var version: AppVersion {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String).flatMap(AppVersion.init) ?? AppVersion("0.0.0")!
    }

    private func showWindow() {
        let window = window ?? makeWindow()
        self.window = window
        // In the Dock only while the window is open.
        NSApp.setActivationPolicy(.regular)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    private func makeWindow() -> NSWindow {
        let view = MainView(
            state: mainState, dictation: dictation, models: models, history: history, shortcuts: shortcuts, updates: updates,
            uninstall: uninstall, permissions: permissions) { [inserter] in inserter.copy($0) }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered,
            defer: false)
        window.title = "Dito"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 480, height: 440)
        window.contentView = NSHostingView(rootView: view)
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("Main")
        return window
    }

    private func makeStatusItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "waveform", accessibilityDescription: "Dito")
        let menu = NSMenu()
        menu.addItem(withTitle: "Start or finish talking", action: #selector(talk), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "History", action: #selector(showHistory), keyEquivalent: "")
        menu.addItem(withTitle: "Settings", action: #selector(showSettings), keyEquivalent: ",")
        menu.addItem(withTitle: "Check for updates", action: #selector(checkForUpdates), keyEquivalent: "")
        menu.items.forEach { $0.target = self }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Dito", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        item.menu = menu
        return item
    }

    /// Without these, ⌘C, ⌘V and ⌘W do nothing in the window.
    private static func makeMainMenu() -> NSMenu {
        let app = NSMenu()
        app.addItem(withTitle: "Quit Dito", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a")
        let window = NSMenu(title: "Window")
        window.addItem(withTitle: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w")
        let main = NSMenu()
        for submenu in [app, edit, window] {
            let item = NSMenuItem()
            item.submenu = submenu
            main.addItem(item)
        }
        return main
    }
}
#endif
