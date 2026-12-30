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
    @State private var isSmall = false

    var body: some View {
        Group {
            if models.isReady {
                HStack(spacing: 0) {
                    // Above the page, so its edge can be dragged from both sides.
                    Sidebar(state: state, isWindowSmall: isSmall).zIndex(1)
                    Theme.rule.frame(width: 1)
                    page.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .onGeometryChange(for: Bool.self) { $0.size.width < 600 } action: { isSmall = $0 }
                .animation(.smooth(duration: 0.3), value: isSmall)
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

    @ViewBuilder private var page: some View {
        switch state.page {
        case .history:
            HistoryView(
                store: history, dictation: dictation,
                startHint: "Press \(shortcuts.shortcut.keys.joined(separator: " ")) and talk.",
                isSearchAsked: state.isSearchAsked, onCopy: onCopy)
        case .settings:
            SettingsView(
                store: models, shortcuts: shortcuts, updates: updates, history: history, uninstall: uninstall,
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
}
#endif
