import Foundation
import Testing
@testable import DitoKit

@MainActor
struct MainViewStateTests {
    @Test func searchingFromSettingsOpensHistory() {
        let state = MainViewState(defaults: temporaryDefaults())
        state.page = .settings
        state.search()
        #expect(state.page == .history && state.isSearchAsked)
        state.page = .settings
        #expect(!state.isSearchAsked)
    }

    @Test func theAppearanceCanFollowTheMacAgain() {
        let defaults = temporaryDefaults()
        let state = MainViewState(defaults: defaults)
        state.choose(.dark)
        #expect(MainViewState(defaults: defaults).chosenScheme == .dark)
        state.choose(nil)
        #expect(state.chosenScheme == nil && MainViewState(defaults: defaults).chosenScheme == nil)
    }

    @Test func theSidePanelKeepsItsWidth() {
        let defaults = temporaryDefaults()
        let state = MainViewState(defaults: defaults)
        #expect(state.sidebarWidth == 208 && !state.isSidebarMinimised)
        state.resizeSidebar(to: 240)
        #expect(MainViewState(defaults: defaults).sidebarWidth == 240)
        state.resizeSidebar(to: 900)
        #expect(state.sidebarWidth == 320)
        state.resizeSidebar(to: 140)
        #expect(state.sidebarWidth == 160 && !state.isSidebarMinimised)
    }

    @Test func theSidePanelFoldsAndComesBackAsItWas() {
        let defaults = temporaryDefaults()
        let state = MainViewState(defaults: defaults)
        state.resizeSidebar(to: 240)
        state.resizeSidebar(to: 90)
        #expect(state.isSidebarMinimised && MainViewState(defaults: defaults).isSidebarMinimised)
        state.toggleSidebar()
        #expect(!state.isSidebarMinimised && state.sidebarWidth == 240)
    }

    @Test func notesBlurOnlyWhereTheyLeaveTheList() {
        // At the top, nothing is blurred.
        #expect(ScrollEdge.strength(contentTop: 0) == 0 && ScrollEdge.strength(contentTop: -100) == 1)
        #expect(ScrollEdge.blur(top: 0, bottom: 30, strength: 0) == 0)
        // Scrolled, a line is sharp below the edge and blurred at it.
        #expect(ScrollEdge.blur(top: 60, bottom: 90, strength: 1) == 0)
        #expect(ScrollEdge.blur(top: -20, bottom: 10, strength: 1) == 7)
        // A tall note stays sharp until its last lines arrive.
        #expect(ScrollEdge.blur(top: -400, bottom: 120, strength: 1) == 0)
    }
}
