#if os(macOS)
import AppKit
import ApplicationServices

/// The place you were typing when you started talking, so the words go back there.
@MainActor
struct FocusTarget {
    private let app: NSRunningApplication
    private let element: AXUIElement?

    /// The focused text box. If none is focused, the text box under the mouse.
    static func current() -> FocusTarget? {
        let front = NSWorkspace.shared.frontmostApplication
        let focused = front.flatMap { focusedElement(in: $0.processIdentifier) }
        if focused.map(isTextBox) != true, let hovered = textBoxUnderMouse() { return hovered }
        guard let front, front != .current else { return nil }
        return FocusTarget(app: front, element: focused)
    }

    /// Brings the app and text box back to the front. False if that didn't work.
    func restore() async -> Bool {
        guard !app.isTerminated else { return false }
        if NSWorkspace.shared.frontmostApplication != app {
            let application = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetAttributeValue(application, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
            app.activate()
            for _ in 0..<20 where NSWorkspace.shared.frontmostApplication != app {
                try? await Task.sleep(for: .milliseconds(30))
            }
            guard NSWorkspace.shared.frontmostApplication == app else { return false }
        }
        if let element {
            AXUIElementSetAttributeValue(element, kAXFocusedAttribute as CFString, kCFBooleanTrue)
            // Give the app a moment to move the caret.
            try? await Task.sleep(for: .milliseconds(40))
        }
        return true
    }

    private static func focusedElement(in process: pid_t) -> AXUIElement? {
        let application = AXUIElementCreateApplication(process)
        // An app that has hung mustn't hold up the dictation.
        AXUIElementSetMessagingTimeout(application, 0.2)
        return element(kAXFocusedUIElementAttribute, of: application)
    }

    private static func textBoxUnderMouse() -> FocusTarget? {
        // Accessibility measures from the top of the main screen, AppKit from the bottom.
        guard let mainHeight = NSScreen.screens.first?.frame.height else { return nil }
        let mouse = NSEvent.mouseLocation
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.2)
        var found: AXUIElement?
        AXUIElementCopyElementAtPosition(system, Float(mouse.x), Float(mainHeight - mouse.y), &found)
        guard let found, isTextBox(found) else { return nil }
        var process: pid_t = 0
        AXUIElementGetPid(found, &process)
        guard let app = NSRunningApplication(processIdentifier: process), app != .current else { return nil }
        return FocusTarget(app: app, element: found)
    }

    private static func isTextBox(_ element: AXUIElement) -> Bool {
        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        return [kAXTextAreaRole, kAXTextFieldRole, kAXComboBoxRole].contains(role as? String)
    }

    private static func element(_ attribute: String, of parent: AXUIElement) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(parent, attribute as CFString, &value) == .success, let value,
              CFGetTypeID(value) == AXUIElementGetTypeID()
        else { return nil }
        return (value as! AXUIElement)
    }
}
#endif
