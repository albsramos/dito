import Foundation
import Observation

/// Which notes you're looking at: a day, a search, the notes behind one swell, or a stretch of the day's line.
@MainActor
@Observable
final class HistoryBrowser {
    var query = "" { didSet { if query != oldValue { showAll() } } }
    /// The search field stays open, even without the pointer on it.
    var isSearchAsked = false
    /// The notes under the pointer, on the line or in the list.
    var pointed: Set<UUID> = []
    /// A stretch of the day picked by dragging the line. Nil when you're looking at everything or one swell.
    private(set) var range: DayRange?
    private var chosen: Set<UUID> = []
    /// Nil is today, so the window moves on by itself after midnight.
    private var pastDay: Date?

    @ObservationIgnored private let store: HistoryStore
    @ObservationIgnored let calendar: Calendar
    @ObservationIgnored private let now: () -> Date

    init(store: HistoryStore, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        self.store = store
        self.calendar = calendar
        self.now = now
    }

    var isSearching: Bool { !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var isToday: Bool { pastDay == nil }
    var day: Date { pastDay ?? calendar.startOfDay(for: now()) }
    /// The nearest days before and after this one that have notes. Today always counts.
    var older: Date? {
        let start = day
        return isSearching ? nil : store.items.first { $0.createdAt < start }.map { calendar.startOfDay(for: $0.createdAt) }
    }

    var newer: Date? {
        if isSearching || isToday { return nil }
        let end = nextDay
        return calendar.startOfDay(for: store.items.last { $0.createdAt >= end }?.createdAt ?? now())
    }

    var title: String {
        if isSearching { return "All days" }
        if isToday { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    /// The day's notes, for the line. While searching, only the ones that match.
    var dayNotes: [HistoryItem] {
        let start = day, end = nextDay
        return store.matching(query).filter { $0.createdAt >= start && $0.createdAt < end }
    }

    /// The notes picked on the line, without any deleted since.
    var picked: Set<UUID> { chosen.isEmpty ? [] : chosen.intersection(dayNotes.map(\.id)) }

    /// Notes whose time falls inside the dragged range.
    var ranged: Set<UUID> {
        guard let range else { return [] }
        return Set(dayNotes.filter { range.contains(hour(of: $0)) }.map(\.id))
    }

    /// Pinned notes of any day stay on top today.
    var pinned: [HistoryItem] {
        isSearching || !isToday || !picked.isEmpty || range != nil ? [] : store.items.filter(\.isPinned)
    }

    var notes: [HistoryItem] {
        let picked = picked
        if !picked.isEmpty { return dayNotes.filter { picked.contains($0.id) } }
        if isSearching { return store.matching(query) }
        // A range keeps every note of the day, including pinned ones, and the list fades the rest.
        if range != nil { return dayNotes }
        return isToday ? dayNotes.filter { !$0.isPinned } : dayNotes
    }

    /// True when a range is on and this note sits outside it.
    func isOutside(_ item: HistoryItem) -> Bool {
        guard let range else { return false }
        return !range.contains(hour(of: item))
    }

    /// Picks the notes behind a swell. The same ones again, or none, bring everything back.
    func pick(_ notes: Set<UUID>) {
        range = nil
        chosen = notes == picked ? [] : notes
    }

    /// Drags a stretch of the day. A missing range, or one too small to mean anything, shows everything again.
    func select(_ range: DayRange?) {
        chosen = []
        self.range = range
    }

    func showAll() {
        chosen = []
        range = nil
    }

    func showToday() {
        query = ""
        show(nil)
    }

    func show(_ day: Date?) {
        showAll()
        pointed = []
        pastDay = day.flatMap { calendar.isDate($0, inSameDayAs: now()) ? nil : calendar.startOfDay(for: $0) }
    }

    func hour(of item: HistoryItem) -> Double { DayShape.hour(of: item.createdAt, calendar: calendar) }

    private var nextDay: Date { calendar.date(byAdding: .day, value: 1, to: day) ?? .distantFuture }
}
