#if os(macOS)
import AppKit
import SwiftUI

/// Click it, then press the keys you want. Esc keeps the current ones.
struct ShortcutRecorder: View {
    let store: ShortcutStore
    @State private var monitor: Any?
    @State private var isPressed = false

    var body: some View {
        Button {
            store.isRecording ? stop() : start()
        } label: {
            if store.isRecording {
                Text("Press the keys").font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.secondaryText)
            } else {
                KeyCaps(shortcut: store.shortcut, isPressed: isPressed)
            }
        }
        .buttonStyle(PressReader(isPressed: $isPressed))
        .contentShape(.rect)
        .help("Click to change")
        .accessibilityLabel("Shortcut to start and finish")
        .accessibilityValue(store.shortcut.title)
        .onDisappear(perform: stop)
    }

    private func start() {
        store.beginRecording()
        var globe = GlobePress()
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            if event.type == .flagsChanged {
                if globe.isFinished(by: event) { store.record(.globe) }
            } else {
                let pressed = Shortcut(event: event)
                if pressed == .escape { stop() } else { store.record(pressed) }
            }
            if !store.isRecording { removeMonitor() }
            return nil
        }
    }

    private func stop() {
        removeMonitor()
        store.cancelRecording()
    }

    private func removeMonitor() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

/// Tells the keys when they're held down, so they sink like real ones.
private struct PressReader: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, isDown in withAnimation(.snappy(duration: 0.12)) { isPressed = isDown } }
    }
}

extension Shortcut {
    init(event: NSEvent) {
        var modifiers: Modifiers = []
        if event.modifierFlags.contains(.control) { modifiers.insert(.control) }
        if event.modifierFlags.contains(.option) { modifiers.insert(.option) }
        if event.modifierFlags.contains(.shift) { modifiers.insert(.shift) }
        if event.modifierFlags.contains(.command) { modifiers.insert(.command) }
        let code = Int(event.keyCode)
        // Without modifiers, so Option + D is "D" and not "∂".
        let typed = event.characters(byApplyingModifiers: [])?.uppercased() ?? ""
        self.init(keyCode: code, keyName: Self.specialKeys[code] ?? (typed.isEmpty ? "Key \(code)" : typed), modifiers: modifiers)
    }

    private static let specialKeys: [Int: String] = [
        36: "Return", 48: "Tab", 49: "Space", 51: "Delete", 53: "Esc", 76: "Enter", 117: "Forward Delete",
        115: "Home", 119: "End", 116: "Page Up", 121: "Page Down", 123: "←", 124: "→", 125: "↓", 126: "↑",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8", 101: "F9", 109: "F10",
        103: "F11", 111: "F12", 105: "F13", 107: "F14", 113: "F15", 106: "F16", 64: "F17", 79: "F18", 80: "F19",
    ]
}
#endif
