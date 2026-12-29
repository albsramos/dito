import AppIntents
import DitoKit
import SwiftUI

@main
struct DitoApp: App {
    private let app = PhoneApp.shared
    private let island: IslandController

    init() {
        let app = PhoneApp.shared
        let island = IslandController(dictation: app.dictation)
        self.island = island
        app.onPhaseChange = { island.phaseChanged(to: $0) }
        #if DEBUG
        if ProcessInfo.processInfo.environment["DITO_DEMO"] == "island" { Task { await island.replayOpening() } }
        #endif
        TalkActions.toggle = {
            guard app.isReady || app.dictation.phase.isActive else { throw NotReady() }
            await app.dictation.toggle()
        }
        TalkActions.pauseOrResume = { app.dictation.phase == .paused ? app.dictation.resume() : app.dictation.pause() }
        TalkActions.cancel = { app.dictation.cancel() }
    }

    var body: some Scene {
        WindowGroup { PhoneView(app: app) }
    }
}

struct NotReady: Error, CustomLocalizedStringResourceConvertible {
    var localizedStringResource: LocalizedStringResource { "Open Dito first to finish setting it up." }
}

/// Puts Talk in the Shortcuts app and lets Siri find it.
struct TalkShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TalkIntent(), phrases: ["Talk with \(.applicationName)"], shortTitle: "Talk", systemImageName: "waveform")
    }
}
