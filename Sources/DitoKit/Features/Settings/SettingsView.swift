#if os(macOS)
import SwiftUI

/// One part of Settings at a time. The side panel picks which.
struct SettingsView: View {
    let state: MainViewState
    let store: ModelStore
    let shortcuts: ShortcutStore
    let updates: UpdateStore
    let history: HistoryStore
    let uninstall: UninstallStore
    let permissions: PermissionStore

    var body: some View {
        switch state.settingsPage {
        case .models:
            ModelsPage(store: store)
        case .shortcut:
            SettingsPage(title: "Shortcut", caption: "Start and finish from any app.") {
                Tile { ShortcutRow(store: shortcuts) }
            }
        case .words:
            SettingsPage(title: "Your words", caption: "Names and terms to spell your way.") {
                Tile { WordsEditor(store: store) }
            }
        case .privacy:
            SettingsPage(title: "Privacy and permissions", caption: "Where your voice goes, and what macOS lets Dito do.") {
                Tile { VoicePlace(provider: store.defaultModel?.provider, fallback: store.fallback) }
                Tile { PermissionRows(store: permissions) }
            }
        case .general:
            GeneralPage(state: state, updates: updates, history: history, uninstall: uninstall)
        }
    }
}

/// A title, and tiles that scroll under it.
struct SettingsPage<Content: View>: View {
    let title: String
    let caption: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                PageTitle(title: title, caption: caption).padding(.bottom, 8)
                content
            }
            .padding(EdgeInsets(top: 24, leading: 22, bottom: 22, trailing: 22))
            .frame(maxWidth: Theme.pageWidth)
            .frame(maxWidth: .infinity)
        }
        // With a mouse, a scroll bar that comes and goes would push the tiles sideways.
        .scrollIndicators(.never)
    }
}

struct PageTitle: View {
    let title: String
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            Text(caption)
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct Tile<Content: View>: View {
    var padding = 16.0
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.sidebar)
            // While a tile opens, its content never shows outside it.
            .clipShape(.rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.rule) }
    }
}

private struct ShortcutRow: View {
    let store: ShortcutStore

    var body: some View {
        VStack(spacing: 14) {
            ShortcutRecorder(store: store).frame(height: 92)
            VStack(spacing: 3) {
                Text("Start and finish").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.text)
                Text(store.caption)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
#endif
