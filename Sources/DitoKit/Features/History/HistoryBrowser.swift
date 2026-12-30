import Foundation
import Observation

/// Which notes you're looking at: a day, a search, or the notes behind one swell of the day's line.
@MainActor
@Observable
final class HistoryBrowser {
    var query = "" { didSet { if query != oldValue { showAll() } } }
    /// The search field stays open, even without the pointer on it.
    var isSearchAsked = false
    /// The notes under the pointer, on the line or in the list.
    var pointed: Set<UUID> = []
    private var chosen: Set<UUID> = []
    /// Nil is today, so the window moves on by itself after midnight.
    private var pastDay: Date?

    @ObservationIgnored private let store: HistoryStore
    @ObservationIgnored private let calendar: Calendar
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

    /// Pinned notes of any day stay on top today.
    var pinned: [HistoryItem] { isSearching || !isToday || !picked.isEmpty ? [] : store.items.filter(\.isPinned) }

    var notes: [HistoryItem] {
        let picked = picked
        if !picked.isEmpty { return dayNotes.filter { picked.contains($0.id) } }
        if isSearching { return store.matching(query) }
        return isToday ? dayNotes.filter { !$0.isPinned } : dayNotes
    }

    /// Picks the notes behind a swell. The same ones again, or none, bring everything back.
    func pick(_ notes: Set<UUID>) { chosen = notes == picked ? [] : notes }

    func showAll() { chosen = [] }

    func showToday() {
        query = ""
        show(nil)
    }

    func show(_ day: Date?) {
        showAll()
        pointed = []
        pastDay = day.flatMap { calendar.isDate($0, inSameDayAs: now()) ? nil : calendar.startOfDay(for: $0) }
    }

    private var nextDay: Date { calendar.date(byAdding: .day, value: 1, to: day) ?? .distantFuture }
}
