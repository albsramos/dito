#if os(macOS)
import AppKit
import SwiftUI

/// The pages on the left. Drag its edge to resize it, or fold it to icons.
struct Sidebar: View {
    let state: MainViewState
    /// A small window has no room for the names, so there's nothing to resize or unfold.
    let isWindowSmall: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced
    @State private var widthBeforeDrag: Double?

    /// Wide enough for the window's close, minimise and zoom buttons.
    private static let smallWidth = 78.0
    private var isSmall: Bool { isWindowSmall || state.isSidebarMinimised }
    /// Below this, the name would touch the buttons next to it.
    private var isSettingsNamed: Bool { !isSmall && state.sidebarWidth >= 200 }
    private var width: Double { isSmall ? Self.smallWidth : state.sidebarWidth }

    var body: some View {
        VStack(spacing: 4) {
            // Room for the window's buttons.
            Color.clear.frame(height: 22)
            navigation.animation(.smooth(duration: 0.3), value: state.page)
            Spacer()
            tools.animation(motion, value: isSettingsNamed)
        }
        .padding(8)
        .frame(width: width)
        .background(Theme.sidebar.opacity(0.5))
        .overlay(alignment: .trailing) { if !isWindowSmall { edge.offset(x: 5) } }
    }

    /// The pages, or the parts of Settings. One fades out as the other slides in from the right.
    private var navigation: some View {
        ZStack(alignment: .top) {
            if state.page == .history {
                SidebarButton(
                    title: "History", systemImage: "clock.arrow.circlepath", isSelected: true, isNameShown: !isSmall
                ) { state.page = .history }
                .transition(.opacity)
            } else {
                sections.transition(isMotionReduced ? .opacity : .opacity.combined(with: .offset(x: 24)))
            }
        }
    }

    private var sections: some View {
        VStack(spacing: 4) {
            SidebarButton(title: isSmall ? "Back to History" : "Settings", systemImage: "chevron.left", isSelected: false, isNameShown: !isSmall) {
                state.page = .history
            }
            .accessibilityHint("Goes back to History")
            .padding(.bottom, 4)
            ForEach(MainViewState.SettingsPage.allCases) { page in
                SidebarButton(
                    title: page.title, systemImage: page.systemImage, isSelected: state.settingsPage == page, isNameShown: !isSmall
                ) { state.settingsPage = page }
            }
        }
    }

    /// A row while the panel is open, a column once it's folded.
    private var tools: some View {
        let layout = isSmall ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
        return layout {
            // The way to the other page.
            if state.page == .history {
                SidebarButton(title: "Settings", systemImage: "gearshape", isSelected: false, isNameShown: isSettingsNamed) {
                    state.page = .settings
                }
            } else {
                SidebarButton(title: "History", systemImage: "clock.arrow.circlepath", isSelected: false, isNameShown: isSettingsNamed) {
                    state.page = .history
                }
            }
            if !isSmall, !isSettingsNamed { Spacer(minLength: 0) }
            IconButton(
                title: scheme == .dark ? "Switch to light mode" : "Switch to dark mode", systemImage: scheme == .dark ? "sun.max" : "moon"
            ) { state.choose(scheme == .dark ? .light : .dark) }
            if !isWindowSmall {
                IconButton(title: isSmall ? "Expand the side panel (⌃⌘S)" : "Minimise the side panel (⌃⌘S)", systemImage: "sidebar.left") {
                    withAnimation(motion) { state.toggleSidebar() }
                }
                .keyboardShortcut("s", modifiers: [.control, .command])
            }
        }
    }

    /// The line on the right, with room around it for the pointer.
    private var edge: some View {
        Color.clear
            .frame(width: 10)
            .contentShape(.rect)
            .onHover { $0 ? NSCursor.resizeLeftRight.push() : NSCursor.pop() }
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { drag in
                        let start = widthBeforeDrag ?? width
                        widthBeforeDrag = start
                        resize(to: start + drag.translation.width)
                    }
                    .onEnded { _ in widthBeforeDrag = nil }
            )
            .accessibilityHidden(true)
    }

    /// The edge follows the pointer exactly. Only folding and unfolding is animated.
    private func resize(to width: Double) {
        let isFolding = (width < MainViewState.sidebarWidths.lowerBound - 30) != state.isSidebarMinimised
        withAnimation(isFolding ? motion : nil) { state.resizeSidebar(to: width) }
    }

    private var motion: Animation? { isMotionReduced ? nil : .smooth(duration: 0.3) }
}

extension MainViewState.SettingsPage {
    var title: String {
        switch self {
        case .models: "Models"
        case .shortcut: "Shortcut"
        case .words: "Your words"
        case .privacy: "Privacy"
        case .general: "General"
        }
    }

    var systemImage: String {
        switch self {
        case .models: "waveform"
        case .shortcut: "keyboard"
        case .words: "text.bubble"
        case .privacy: "checkmark.shield"
        case .general: "slider.horizontal.3"
        }
    }
}

private struct SidebarButton: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let isNameShown: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage).font(.system(size: 14)).frame(width: 16)
                if isNameShown {
                    Text(title).font(.system(size: 14, weight: .medium)).lineLimit(1).fixedSize().transition(.opacity)
                    Spacer(minLength: 0)
                }
            }
            .foregroundStyle(isSelected || isHovered ? Theme.text : Theme.secondaryText)
            .padding(.horizontal, 10)
            .frame(maxWidth: isNameShown ? .infinity : 36)
            .frame(height: 36)
            .background(isSelected || isHovered ? Theme.hover : .clear, in: .rect(cornerRadius: 8))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(isNameShown ? "" : title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
#endif
