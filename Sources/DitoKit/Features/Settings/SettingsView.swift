#if os(macOS)
import SwiftUI

struct SettingsView: View {
    let store: ModelStore
    let shortcuts: ShortcutStore
    let updates: UpdateStore
    let history: HistoryStore
    let uninstall: UninstallStore
    let permissions: PermissionStore

    var body: some View {
        ScrollViewReader { reader in
            ScrollView { tiles }
                // The menu bar can start a check, so bring the answer into view.
                .onChange(of: updates.state, initial: true) { _, state in
                    if state != .idle { reader.scrollTo("updates", anchor: .bottom) }
                }
        }
        .onDisappear(perform: updates.forget)
    }

    private var tiles: some View {
        VStack(spacing: 12) {
            Tile { ModelPicker(store: store) }
            HStack(spacing: 12) {
                PictureTile(title: "Start and finish", caption: shortcuts.problem ?? "Click the keys to change them. Esc cancels.") {
                    ShortcutRecorder(store: shortcuts)
                }
                PictureTile(
                    title: "Your voice stays on this Mac",
                    caption: "Dito only goes online when you download a model or check for updates."
                ) { MacPicture() }
            }
            .fixedSize(horizontal: false, vertical: true)
            Tile { PermissionRows(store: permissions) }
            Tile { HistorySettings(store: history) }
            Tile { UpdateRow(store: updates) }.id("updates")
            Tile { UninstallRow(store: uninstall) }
        }
        .frame(maxWidth: 900)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct Tile<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.sidebar, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.rule) }
    }
}

private struct PictureTile<Picture: View>: View {
    let title: String
    let caption: String
    @ViewBuilder let picture: Picture

    var body: some View {
        Tile {
            VStack(alignment: .leading, spacing: 3) {
                picture.frame(maxWidth: .infinity).frame(height: 92)
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.text).padding(.top, 8)
                Text(caption)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
        }
    }
}

/// A Mac with the wave inside it, going nowhere.
private struct MacPicture: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { context, size in
            WaveThreads(
                left: 6, width: size.width - 12, centre: size.height / 2, height: size.height * 0.28, lineWidth: 1.4,
                rings: 5, glow: 0.4, isOnLight: scheme == .light
            ).draw(in: &context, time: 4)
        }
        .frame(width: 124, height: 78)
        .overlay {
            UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 3, bottomTrailingRadius: 3, topTrailingRadius: 9)
                .strokeBorder(Theme.secondaryText, lineWidth: 2)
        }
        .accessibilityHidden(true)
    }
}
#endif
