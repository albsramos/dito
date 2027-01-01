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
        return HistoryItem(text: text, createdAt: date, isPinned: isPinned)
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
        browser.select(DayRange(12, 15))
        browser.query = "mia"
        #expect(browser.range == nil)
        #expect(browser.title == "All days")
        #expect(browser.notes.map(\.text) == ["mia", "train to mia"])
        #expect(browser.dayNotes.map(\.text) == ["mia"])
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

    @Test func draggingARangeKeepsTheDayAndFadesNotesOutsideIt() throws {
        let (browser, items) = try makeBrowser()
        browser.select(DayRange(12, 15))
        #expect(browser.picked.isEmpty)
        #expect(browser.notes.map(\.text) == ["dentist", "mia"])
        #expect(browser.pinned.isEmpty)
        #expect(browser.ranged == [items[0].id])
        #expect(!browser.isOutside(items[0]) && browser.isOutside(items[1]))
        browser.pick([items[1].id])
        #expect(browser.range == nil && browser.notes.map(\.text) == ["mia"])
        browser.select(DayRange(12, 15))
        browser.showAll()
        #expect(browser.range == nil && browser.notes.count == 2 && browser.pinned.count == 1)
    }

    @Test func aRangeStaysOnTheDayAndKeepsItsWidthWhenMoved() {
        let hours = 8...20
        #expect(DayRange(16, 12) == DayRange(12, 16))
        #expect(DayRange(7, 9).clamped(to: hours) == DayRange(8, 9))
        #expect(DayRange(10, 12).moved(by: 10, in: hours) == DayRange(18, 20))
        #expect(DayRange(10, 14).moving(leadingTo: 14.5, in: hours).start == 14 - 1.0 / 60)
        #expect(DayRange(10, 14).moving(trailingTo: 9.5, in: hours).end == 10 + 1.0 / 60)
    }

    @Test func notesInsideARangeAreTheOnesTheSummaryCounts() throws {
        let (_, items) = try makeBrowser()
        let shape = DayShape(items: Array(items[...1]), calendar: calendar)
        #expect(shape.notes(in: DayRange(12, 15)) == [items[0].id])
        #expect(shape.notes(in: DayRange(11, 12)) == [items[1].id])
        #expect(shape.hour(at: 0) == 8 && shape.place(of: 14) == 0.5)
        #expect(DayShape.hour(of: items[1].createdAt, calendar: calendar) == 11 + 42.0 / 60)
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
