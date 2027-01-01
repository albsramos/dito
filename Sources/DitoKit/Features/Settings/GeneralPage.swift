#if os(macOS)
import SwiftUI

/// Appearance, history, updates and uninstalling.
struct GeneralPage: View {
    let state: MainViewState
    let updates: UpdateStore
    let history: HistoryStore
    let uninstall: UninstallStore
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    /// Whatever makes a tile taller or shorter. The tiles below then slide instead of jumping.
    private struct Change: Equatable {
        let update: UpdateStore.State
        let isHistoryKept: Bool
        let problem: String?
    }

    private var motion: Animation? { isMotionReduced ? nil : .smooth(duration: 0.35) }

    var body: some View {
        ScrollViewReader { reader in
            SettingsPage(title: "General", caption: "Appearance, history and updates.") {
                section("Appearance") { AppearancePicker(chosen: state.chosenScheme, onChoose: state.choose) }
                section("History") { HistorySettings(store: history) }
                section("Updates") { UpdateRow(store: updates) }.id("updates")
                section("Uninstall") { UninstallRow(store: uninstall) }
            }
            .animation(motion, value: Change(update: updates.state, isHistoryKept: history.isKept, problem: uninstall.problem))
            // The menu bar can start a check, so bring the answer into view. If you can see it already, nothing moves.
            .onChange(of: updates.state, initial: true) { _, update in
                if update != .idle { withAnimation(motion) { reader.scrollTo("updates") } }
            }
        }
        .onDisappear(perform: updates.forget)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.secondaryText)
                .padding(.leading, 2)
                .accessibilityAddTraits(.isHeader)
            Tile(content: content)
        }
        .padding(.bottom, 10)
    }
}

/// Follow the Mac, light or dark, each drawn as a small window.
private struct AppearancePicker: View {
    /// Nil follows the Mac.
    let chosen: ColorScheme?
    let onChoose: (ColorScheme?) -> Void

    var body: some View {
        HStack(spacing: 12) {
            option("Follow this Mac", nil) {
                // Dark on the left, light on the right.
                TinyWindow().environment(\.colorScheme, .dark)
                    .overlay {
                        GeometryReader { proxy in
                            TinyWindow().environment(\.colorScheme, .light)
                                .mask(alignment: .trailing) { Rectangle().frame(width: proxy.size.width / 2) }
                        }
                    }
            }
            option("Light", .light) { TinyWindow().environment(\.colorScheme, .light) }
            option("Dark", .dark) { TinyWindow().environment(\.colorScheme, .dark) }
        }
    }

    private func option(_ title: String, _ scheme: ColorScheme?, @ViewBuilder picture: () -> some View) -> some View {
        let isChosen = chosen == scheme
        return Button { onChoose(scheme) } label: {
            VStack(alignment: .leading, spacing: 8) {
                picture().frame(height: 70).clipShape(.rect(cornerRadius: 6))
                HStack(spacing: 4) {
                    Text(title).font(.system(size: 13, weight: .medium)).lineLimit(1).minimumScaleFactor(0.85)
                    Spacer(minLength: 0)
                    Image(systemName: "checkmark").font(.system(size: 11, weight: .semibold)).opacity(isChosen ? 1 : 0)
                }
                .foregroundStyle(Theme.text)
            }
            .padding(8)
            .background(isChosen ? Theme.hover : .clear, in: .rect(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(isChosen ? Theme.text : Theme.rule) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// The side panel and two tiles, in the colours of its surroundings.
private struct TinyWindow: View {
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 5) { line(1); line(1) }
                .padding(6)
                .frame(maxHeight: .infinity, alignment: .top)
                .frame(width: 34)
                .background(Theme.hover)
            VStack(alignment: .leading, spacing: 6) {
                line(0.5)
                block
                block
            }
            .padding(7)
        }
        .background(Theme.background)
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.border) }
        .accessibilityHidden(true)
    }

    private var block: some View { RoundedRectangle(cornerRadius: 3).fill(Theme.rule) }

    private func line(_ part: Double) -> some View {
        Capsule().fill(Theme.border).frame(height: 3).scaleEffect(x: part, anchor: .leading)
    }
}
#endif
