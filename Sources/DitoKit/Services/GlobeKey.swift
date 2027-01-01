#if os(macOS)
import AppKit

/// The fn key by itself, which macOS doesn't offer as a shortcut. Needs Accessibility to hear it in other apps.
/// It hears fn, Shift and their like, never what you type: for that it only asks macOS how many keys were pressed.
@MainActor
final class GlobeKey {
    private var press = GlobePress()
    private var monitors: [Any] = []
    private var waiting: Task<Void, Never>?
    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
        if AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) {
            listen()
            return
        }
        // A listener from before it's allowed stays deaf, so wait for the switch.
        waiting = Task { [weak self] in
            while !AXIsProcessTrusted() {
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
            }
            self?.listen()
        }
    }

    func unregister() {
        waiting?.cancel()
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
    }

    private func listen() {
        // The first hears other apps, the second Dito's own window.
        let others = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in self?.hear(event) }
        let own = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.hear(event)
            return event
        }
        monitors = [others, own].compactMap { $0 }
    }

    private func hear(_ event: NSEvent) { if press.isFinished(by: event) { action() } }

    /// What still keeps the key from working, or from doing only this.
    static func advice(for shortcut: Shortcut) -> String? {
        guard shortcut == .globe else { return nil }
        guard AXIsProcessTrusted() else { return "The fn key works once Accessibility is allowed, below." }
        // 0 is "Do Nothing". Without a value, macOS picks something itself.
        let use = UserDefaults(suiteName: "com.apple.HIToolbox")?.object(forKey: "AppleFnUsageType") as? Int
        return use == 0 ? nil : "macOS uses fn too. In System Settings, Keyboard, set the globe key to Do Nothing."
    }
}

extension GlobePress {
    /// For events of the kind `flagsChanged`.
    mutating func isFinished(by event: NSEvent) -> Bool {
        let others = event.modifierFlags.intersection([.control, .option, .shift, .command])
        return change(
            isDown: event.modifierFlags.contains(.function),
            isAlone: Int(event.keyCode) == Shortcut.globe.keyCode && others.isEmpty,
            keys: CGEventSource.counterForEventType(.combinedSessionState, eventType: .keyDown), at: event.timestamp)
    }
}
#endif
