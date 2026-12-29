#if os(macOS)
import AppKit
import ApplicationServices

/// Pastes text where you were typing when you started, then gives you your clipboard back.
public final class TextInserter: TextInserting {
    private var target: FocusTarget?
    private var hasAskedForPermission = false

    public init() {}

    public func rememberTarget() {
        // Asked at the start, so the first dictation already lands in the right place once it's allowed.
        let options = ["AXTrustedCheckOptionPrompt": !hasAskedForPermission] as CFDictionary
        hasAskedForPermission = true
        target = AXIsProcessTrustedWithOptions(options) ? .current() : nil
    }

    public func insert(_ text: String) async -> InsertionResult {
        guard AXIsProcessTrusted(), let target, await target.restore() else {
            copy(text)
            return .copied
        }
        let pasteboard = NSPasteboard.general
        let saved = Self.snapshot(of: pasteboard)
        copy(text)
        // Asks clipboard managers not to keep this one.
        pasteboard.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType"))
        let ours = pasteboard.changeCount
        Self.pressCommandV()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            guard pasteboard.changeCount == ours else { return }
            pasteboard.prepareForNewContents(with: .currentHostOnly)
            pasteboard.writeObjects(saved)
        }
        return .typed
    }

    /// Stays on this Mac: Universal Clipboard doesn't send it to your other devices.
    public func copy(_ text: String) {
        NSPasteboard.general.prepareForNewContents(with: .currentHostOnly)
        NSPasteboard.general.setString(text, forType: .string)
    }

    private static func snapshot(of pasteboard: NSPasteboard) -> [NSPasteboardItem] {
        (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }
    }

    private static func pressCommandV() {
        let vKey: CGKeyCode = 9
        let source = CGEventSource(stateID: .combinedSessionState)
        for isDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: isDown)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }
}
#endif
