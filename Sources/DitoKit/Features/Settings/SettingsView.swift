#if os(macOS)
import SwiftUI

struct SettingsView: View {
    let store: ModelStore
    let shortcuts: ShortcutStore
    let updates: UpdateStore
    let history: HistoryStore
    let uninstall: UninstallStore
    let permissions: PermissionStore
    /// Nil until the page is measured.
    @State private var isPageNarrow: Bool?
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    /// Whatever makes a tile taller or shorter. The tiles below then slide instead of jumping.
    private struct Change: Equatable {
        let update: UpdateStore.State
        let language: SpokenLanguage
        let models: Set<SpeechModel>
        let model: SpeechModel?
        let isDownloading: Bool
        let isHistoryKept: Bool
        let permissions: [Permission: Permission.Status]
        let notices: [String?]
    }

    private var change: Change {
        Change(
            update: updates.state, language: store.language, models: store.installed, model: store.defaultModel,
            isDownloading: !store.downloads.isEmpty, isHistoryKept: history.isKept, permissions: permissions.statuses,
            notices: [store.errorMessage, store.mismatch, shortcuts.problem, uninstall.problem])
    }

    private var isOnline: Bool { store.defaultModel?.isOnline == true }
    private var isNarrow: Bool { isPageNarrow ?? false }
    private var motion: Animation? { isMotionReduced ? nil : .smooth(duration: 0.35) }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView { tiles }
                // With a mouse, a scroll bar that comes and goes would push the tiles sideways.
                .scrollIndicators(.never)
                .onGeometryChange(for: Bool.self) { $0.size.width < 480 } action: { isNarrowNow in
                    withAnimation(isPageNarrow == nil ? nil : motion) { isPageNarrow = isNarrowNow }
                }
                // The menu bar can start a check, so bring the answer into view. If you can see it already, nothing moves.
                .onChange(of: updates.state, initial: true) { _, state in
                    if state != .idle { withAnimation(motion) { reader.scrollTo("updates") } }
                }
        }
        .onDisappear(perform: updates.forget)
    }

    private var tiles: some View {
        VStack(spacing: 12) {
            Tile { ModelPicker(store: store) }
            if isOnline { Tile { WordsEditor(store: store) }.transition(.opacity) }
            let pair = isNarrow ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
            pair {
                PictureTile(
                    title: "Start and finish", caption: shortcuts.problem ?? "Click the keys to change them. Esc cancels.",
                    isRow: isNarrow
                ) {
                    ShortcutRecorder(store: shortcuts)
                }
                PictureTile(
                    title: isOnline ? "Your voice goes to Groq" : "Your voice stays on this Mac",
                    caption: isOnline
                        ? "Groq gets each recording when you finish or pause. Dito keeps no audio."
                        : "Dito only goes online when you download a model or check for updates.",
                    isRow: isNarrow
                ) { MacPicture() }
            }
            .fixedSize(horizontal: false, vertical: true)
            Tile { PermissionRows(store: permissions) }
            Tile { HistorySettings(store: history) }
            Tile { UpdateRow(store: updates) }.id("updates")
            Tile { UninstallRow(store: uninstall) }
        }
        .padding(18)
        .inColumn()
        .animation(motion, value: change)
    }
}

private struct Tile<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.sidebar)
            // While a tile opens, its content never shows outside it.
            .clipShape(.rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.rule) }
    }
}

private struct PictureTile<Picture: View>: View {
    let title: String
    let caption: String
    /// The picture next to the words instead of above them.
    let isRow: Bool
    @ViewBuilder let picture: Picture

    var body: some View {
        Tile {
            let layout = isRow ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 11))
            layout {
                picture.frame(minWidth: 148, maxWidth: isRow ? nil : .infinity).frame(height: isRow ? 78 : 92)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.text)
                    Text(caption)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !isRow { Spacer(minLength: 0) }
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
