#if os(macOS)
import AppKit
import SwiftUI

/// Floats over the notch without ever taking the keyboard from the app you're typing in.
@MainActor
public final class NotchWindow {
    private let store: DictationStore
    private let panel: NSPanel
    private var layout = NotchLayout.withoutNotch
    private let clickAway = ClickAwayMonitor()
    private var shrink: Task<Void, Never>?
    private var screenObserver: (any NSObjectProtocol)?

    public init(store: DictationStore) {
        self.store = store
        panel = NSPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .screenSaver
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rest() }
        }
        rest()
    }

    public func update(for phase: DictationPhase) {
        if store.isInWindow, phase != .idle { return }
        shrink?.cancel()
        // Only while paused: you can still switch apps while you talk.
        if phase == .paused {
            clickAway.start(outside: panel) { [weak self] in Task { await self?.store.putAway() } }
        } else {
            clickAway.stop()
        }
        switch phase {
        case .idle:
            shrink = Task { [weak self] in
                // Wait for the closing animation.
                try? await Task.sleep(for: .milliseconds(700))
                if !Task.isCancelled { self?.rest() }
            }
        case .waking, .failed:
            if !isExpanded { expand() }
        default:
            break
        }
    }

    private var isExpanded: Bool { panel.isVisible && panel.frame.size == layout.windowSize }

    private func expand() {
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? .main else { return }
        show(on: screen, isResting: false)
    }

    /// Between dictations: a click target over the notch, or nothing on screens without one.
    private func rest() {
        guard store.phase == .idle else { return }
        guard let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) else {
            panel.orderOut(nil)
            return
        }
        show(on: screen, isResting: true)
    }

    private func show(on screen: NSScreen, isResting: Bool) {
        let next = NotchLayout(screen: screen)
        if next != layout || panel.contentView == nil || !(panel.contentView is ClickThroughHostingView<NotchView>) {
            layout = next
            panel.contentView = ClickThroughHostingView(rootView: NotchView(store: store, layout: next))
        }
        let size = isResting ? next.notch : next.windowSize
        panel.setFrame(
            NSRect(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height, width: size.width, height: size.height),
            display: true)
        panel.orderFrontRegardless()
    }
}

/// Lets the first click press a button, even though the window never becomes active.
private final class ClickThroughHostingView<Content: View>: NSHostingView<Content> {
    required init(rootView: Content) {
        super.init(rootView: rootView)
        // The window decides its own size, and the notch is outside the safe area.
        sizingOptions = []
        safeAreaRegions = []
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

extension NotchLayout {
    @MainActor
    init(screen: NSScreen) {
        guard screen.safeAreaInsets.top > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea
        else {
            self = .withoutNotch
            return
        }
        self.init(
            notch: CGSize(width: screen.frame.width - left.width - right.width, height: screen.safeAreaInsets.top),
            hasNotch: true)
    }
}
#endif
