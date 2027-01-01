#if os(macOS)
import Observation
import SwiftUI

/// Which page is open, the light or dark choice, and the size of the side panel.
@MainActor
@Observable
final class MainViewState {
    enum Page { case history, settings }
    enum SettingsPage: String, CaseIterable, Identifiable {
        case models, shortcut, words, privacy, general
        var id: String { rawValue }
    }
    var settingsPage = SettingsPage.models
    var page = Page.history { didSet { if page == .settings { isSearchAsked = false } } }
    /// History opens with the search ready to type in.
    private(set) var isSearchAsked = false
    /// Follows the Mac until you choose one yourself.
    private(set) var chosenScheme: ColorScheme?
    private(set) var sidebarWidth: Double
    /// Only icons, no names.
    private(set) var isSidebarMinimised: Bool
    @ObservationIgnored private let defaults: UserDefaults

    static let sidebarWidths = 160.0...320.0

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        chosenScheme = switch defaults.string(forKey: "appearance") {
        case "light": .light
        case "dark": .dark
        default: nil
        }
        let width = defaults.object(forKey: "sidebarWidth") as? Double ?? 208
        sidebarWidth = min(max(width, Self.sidebarWidths.lowerBound), Self.sidebarWidths.upperBound)
        isSidebarMinimised = defaults.bool(forKey: "isSidebarMinimised")
    }

    func search() {
        isSearchAsked = true
        page = .history
    }

    func open(_ settings: SettingsPage) {
        settingsPage = settings
        page = .settings
    }

    /// Nil follows the Mac.
    func choose(_ scheme: ColorScheme?) {
        chosenScheme = scheme
        guard let scheme else { return defaults.removeObject(forKey: "appearance") }
        defaults.set(scheme == .dark ? "dark" : "light", forKey: "appearance")
    }

    /// Dragged far below the narrowest width, the panel folds to its icons.
    func resizeSidebar(to width: Double) {
        isSidebarMinimised = width < Self.sidebarWidths.lowerBound - 30
        if !isSidebarMinimised { sidebarWidth = min(max(width, Self.sidebarWidths.lowerBound), Self.sidebarWidths.upperBound) }
        saveSidebar()
    }

    func toggleSidebar() {
        isSidebarMinimised.toggle()
        saveSidebar()
    }

    private func saveSidebar() {
        defaults.set(sidebarWidth, forKey: "sidebarWidth")
        defaults.set(isSidebarMinimised, forKey: "isSidebarMinimised")
    }
}
#endif
