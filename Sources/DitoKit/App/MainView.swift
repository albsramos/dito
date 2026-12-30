#if os(macOS)
import Observation
import SwiftUI

/// Which page is open, and the light or dark choice.
@MainActor
@Observable
final class MainViewState {
    enum Page { case history, settings }
    var page = Page.history { didSet { if page == .settings { isSearchAsked = false } } }
    /// History opens with the search ready to type in.
    private(set) var isSearchAsked = false
    /// Follows the Mac until you choose one yourself.
    private(set) var chosenScheme: ColorScheme?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        chosenScheme = switch defaults.string(forKey: "appearance") {
        case "light": .light
        case "dark": .dark
        default: nil
        }
    }

    func search() {
        isSearchAsked = true
        page = .history
    }

    func choose(_ scheme: ColorScheme) {
        chosenScheme = scheme
        defaults.set(scheme == .dark ? "dark" : "light", forKey: "appearance")
    }
}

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

    var body: some View {
        Group {
            if models.isReady {
                HStack(spacing: 0) {
                    Sidebar(state: state)
                    Theme.rule.frame(width: 1)
                    page.frame(maxWidth: .infinity, maxHeight: .infinity)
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

private struct Sidebar: View {
    let state: MainViewState
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 0) {
            // Room for the window's close, minimise and zoom buttons.
            Color.clear.frame(height: 26)
            SidebarButton(title: "History", systemImage: "clock.arrow.circlepath", isSelected: state.page == .history) {
                state.page = .history
            }
            Spacer()
            HStack(spacing: 4) {
                SidebarButton(title: "Settings", systemImage: "gearshape", isSelected: state.page == .settings) {
                    state.page = .settings
                }
                IconButton(
                    title: scheme == .dark ? "Switch to light mode" : "Switch to dark mode",
                    systemImage: scheme == .dark ? "sun.max" : "moon"
                ) { state.choose(scheme == .dark ? .light : .dark) }
            }
        }
        .padding(8)
        .frame(width: 188)
        .background(Theme.sidebar.opacity(0.5))
    }
}

private struct SidebarButton: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage).font(.system(size: 14)).frame(width: 16)
                Text(title).font(.system(size: 14, weight: .medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(isSelected || isHovered ? Theme.text : Theme.secondaryText)
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(isSelected || isHovered ? Theme.hover : .clear, in: .rect(cornerRadius: 8))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
#endif
