#if os(macOS)
import Carbon.HIToolbox

/// A shortcut that works in every app. Needs no special permission.
@MainActor
public final class HotKey {
    private static var actions: [UInt32: () -> Void] = [:]
    private static var nextID: UInt32 = 1
    private static var isHandlerInstalled = false

    private let id: UInt32
    private var reference: EventHotKeyRef?

    /// Nil if macOS or another app already uses the shortcut.
    public init?(_ shortcut: Shortcut, action: @escaping () -> Void) {
        id = Self.nextID
        Self.nextID += 1
        Self.installHandler()
        Self.actions[id] = action
        let hotKeyID = EventHotKeyID(signature: 0x4449_544F, id: id)  // "DITO"
        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode), shortcut.modifiers.carbonFlags, hotKeyID, GetApplicationEventTarget(), 0, &reference)
        guard status == noErr else {
            Self.actions[id] = nil
            return nil
        }
    }

    public func unregister() {
        if let reference { UnregisterEventHotKey(reference) }
        reference = nil
        Self.actions[id] = nil
    }

    private static func installHandler() {
        guard !isHandlerInstalled else { return }
        isHandlerInstalled = true
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, _ in
                var hotKeyID = EventHotKeyID()
                GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                    MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
                let id = hotKeyID.id
                DispatchQueue.main.async { HotKey.actions[id]?() }
                return noErr
            }, 1, &pressed, nil, nil)
    }
}

private extension Shortcut.Modifiers {
    var carbonFlags: UInt32 {
        var flags = 0
        if contains(.control) { flags |= controlKey }
        if contains(.option) { flags |= optionKey }
        if contains(.shift) { flags |= shiftKey }
        if contains(.command) { flags |= cmdKey }
        return UInt32(flags)
    }
}
#endif
