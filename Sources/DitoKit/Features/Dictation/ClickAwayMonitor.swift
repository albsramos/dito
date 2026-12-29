#if os(macOS)
import AppKit

/// Notices clicks anywhere outside one window, in Dito or in any other app.
@MainActor
final class ClickAwayMonitor {
    private var monitors: [Any] = []

    func start(outside window: NSWindow, action: @escaping @MainActor () -> Void) {
        stop()
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]
        // Clicks in other apps. Watching the mouse needs no permission.
        if let others = NSEvent.addGlobalMonitorForEvents(matching: clicks, handler: { _ in
            MainActor.assumeIsolated { action() }
        }) { monitors.append(others) }
        // Clicks in Dito's own windows.
        if let own = NSEvent.addLocalMonitorForEvents(matching: clicks, handler: { [weak window] event in
            MainActor.assumeIsolated { if event.window !== window { action() } }
            return event
        }) { monitors.append(own) }
    }

    func stop() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
    }
}
#endif
