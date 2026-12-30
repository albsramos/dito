import Foundation
import Testing
@testable import DitoKit

@MainActor
struct HistoryBrowserTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func note(_ text: String, day: Int, hour: Int, minute: Int = 0, isPinned: Bool = false) -> HistoryItem {
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
        return HistoryItem(text: text, createdAt: date, mode: .note, isPinned: isPinned)
    }

    /// Newest first, like the real history. "Today" is the 30th.
    private func makeBrowser() throws -> (HistoryBrowser, [HistoryItem]) {
        let items = [
            note("dentist", day: 30, hour: 14), note("mia", day: 30, hour: 11, minute: 42),
            note("third", day: 28, hour: 16, minute: 15), note("second", day: 28, hour: 16, minute: 5),
            note("train to mia", day: 28, hour: 9, isPinned: true),
        ]
        let file = temporaryFile()
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(items).write(to: file)
        let store = HistoryStore(file: file, defaults: temporaryDefaults())
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 18))!
        return (HistoryBrowser(store: store, calendar: calendar, now: { now }), items)
    }

    @Test func showsOneDayAndSkipsEmptyOnes() throws {
        let (browser, _) = try makeBrowser()
        #expect(browser.title == "Today" && browser.newer == nil)
        #expect(browser.notes.map(\.text) == ["dentist", "mia"])
        #expect(browser.pinned.map(\.text) == ["train to mia"])
        browser.show(browser.older)
        #expect(browser.notes.map(\.text) == ["third", "second", "train to mia"])
        #expect(browser.pinned.isEmpty && browser.older == nil)
        browser.show(browser.newer)
        #expect(browser.isToday)
    }

    @Test func pickingASwellFoldsTheListAndPickingAgainBringsItBack() throws {
        let (browser, items) = try makeBrowser()
        browser.pick([items[1].id])
        #expect(browser.notes.map(\.text) == ["mia"] && browser.pinned.isEmpty)
        browser.pick([items[1].id])
        #expect(browser.notes.count == 2 && browser.pinned.count == 1)
        browser.pick([items[0].id])
        browser.pick([])
        #expect(browser.notes.count == 2)
    }

    @Test func searchLooksAtEveryDay() throws {
        let (browser, items) = try makeBrowser()
        browser.pick([items[0].id])
        browser.query = "mia"
        #expect(browser.title == "All days")
        #expect(browser.notes.map(\.text) == ["mia", "train to mia"])
        #expect(browser.dayNotes.map(\.text) == ["mia"])
    }

    @Test func searchingFromSettingsOpensHistory() {
        let state = MainViewState(defaults: temporaryDefaults())
        state.page = .settings
        state.search()
        #expect(state.page == .history && state.isSearchAsked)
        state.page = .settings
        #expect(!state.isSearchAsked)
    }

    @Test func notesCloseTogetherShareASwell() throws {
        let (_, items) = try makeBrowser()
        let shape = DayShape(items: Array(items[2...]), calendar: calendar)
        #expect(shape.hours == 8...20 && shape.labels == [8, 12, 16, 20])
        #expect(shape.notes(near: 8.1 / 12) == [items[2].id, items[3].id])
        #expect(shape.notes(near: 1.0 / 12) == [items[4].id])
        #expect(shape.notes(near: 0.4).isEmpty)
    }

    @Test func theLineGrowsForEarlyAndLateNotes() {
        let items = [note("early", day: 30, hour: 5), note("late", day: 30, hour: 23, minute: 30)]
        let shape = DayShape(items: items, calendar: calendar)
        #expect(shape.hours.lowerBound <= 5 && shape.hours.upperBound == 24)
        #expect(shape.labels.count == 4 && (24 - shape.hours.lowerBound) % 3 == 0)
    }

    @Test func pickedNotesStandOut() throws {
        let (_, items) = try makeBrowser()
        let shape = DayShape(items: Array(items[...1]), calendar: calendar)
        let step = Int((11.7 - 8) / 12 * Double(DayShape.steps))
        #expect(shape.heights(picked: [items[1].id])[step] > shape.heights(picked: [])[step])
        #expect(shape.heights(picked: [items[0].id])[step] < shape.heights(picked: [])[step])
        #expect(shape.lights(on: [items[1].id])[step] > 0.9 && shape.lights(on: [items[0].id])[step] < 0.3)
    }
}
