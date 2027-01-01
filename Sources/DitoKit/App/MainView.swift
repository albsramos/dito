#if os(macOS)
import SwiftUI

struct MainView: View {
    let state: MainViewState
    let dictation: DictationStore
    let models: ModelStore
    let history: HistoryStore
    let shortcuts: ShortcutStore
    let updates: UpdateStore
    let uninstall: UninstallStore
    let permissions: PermissionStore
    let onCopy: (String) -> Void
    /// Nil until the window is measured, so a small one opens folded instead of folding in front of you.
    @State private var isSmall: Bool?
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        Group {
            if models.isReady {
                HStack(spacing: 0) {
                    // Above the page, so its edge can be dragged from both sides.
                    Sidebar(state: state, isWindowSmall: isSmall ?? false).zIndex(1)
                    Theme.rule.frame(width: 1)
                    page.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                // The window's width, even if the page would like more before the side panel folds.
                .frame(minWidth: 0, maxWidth: .infinity)
                .onGeometryChange(for: Bool.self) { $0.size.width < 600 } action: { isSmallNow in
                    withAnimation(isSmall == nil || isMotionReduced ? nil : .smooth(duration: 0.3)) { isSmall = isSmallNow }
                }
                .transition(.opacity)
            } else {
                WelcomeView(store: models).transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.4), value: models.isReady)
        .background(WindowGlass())
        .ignoresSafeArea()
        .preferredColorScheme(state.chosenScheme)
    }

    private var page: some View {
        // Settings slide in from the right as History fades, and back again.
        ZStack {
            switch state.page {
            case .history:
                HistoryView(
                    store: history, dictation: dictation,
                    startHint: "Press \(shortcuts.shortcut.keys.joined(separator: " ")) and talk.",
                    isSearchAsked: state.isSearchAsked, onCopy: onCopy
                )
                .transition(.opacity)
            case .settings:
                settings.transition(isMotionReduced ? .opacity : .opacity.combined(with: .offset(x: 24)))
            }
        }
        .animation(.smooth(duration: 0.3), value: state.page)
    }

    private var settings: some View {
        SettingsView(
            state: state, store: models, shortcuts: shortcuts, updates: updates, history: history, uninstall: uninstall,
            permissions: permissions)
        // On the History page, the magnifier has this shortcut.
        .background {
            Button("Search history", action: state.search)
                .keyboardShortcut("f", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
    }
}
#endif
