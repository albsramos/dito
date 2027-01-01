import SwiftUI

/// The day and its arrows, search, and on the Mac a button to talk. Below them, the day's line.
struct HistoryHeader: View {
    @Bindable var browser: HistoryBrowser
    /// Nil on the iPhone, which has its own button and panel for talking.
    let dictation: DictationStore?
    let lineHeight: Double
    let isDeleteShown: Bool
    let onDeleteAll: () -> Void
    @State private var width = 0.0

    /// Too little room for the search next to the buttons, so it gets its own line.
    private var isNarrow: Bool { dictation != nil && width > 0 && width < 540 }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                arrow("Day before", "chevron.left", to: browser.older)
                Text(browser.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                    .contentTransition(.opacity)
                    .frame(minWidth: 84)
                    .fixedSize()
                    .accessibilityAddTraits(.isHeader)
                arrow("Day after", "chevron.right", to: browser.newer)
                Spacer(minLength: 0).layoutPriority(-1)
                if !isNarrow { HistorySearch(text: $browser.query, isAsked: $browser.isSearchAsked) }
                if isDeleteShown { IconButton(title: "Delete all", systemImage: "trash.fill", action: onDeleteAll) }
                if let dictation { TalkButtons(store: dictation, onStart: browser.showToday) }
            }
            .padding(EdgeInsets(top: 12, leading: 14, bottom: 4, trailing: 14))
            .inColumn()
            if isNarrow {
                HistorySearch(text: $browser.query, isAsked: $browser.isSearchAsked, isAlwaysOpen: true)
                    .padding(EdgeInsets(top: 4, leading: 14, bottom: 8, trailing: 14))
            }
            line
            caption.frame(minHeight: 24, alignment: .top)
            if browser.range != nil, !isLive { rangeSummary }
        }
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
    }

    private var line: some View {
        DayLine(
            shape: DayShape(items: browser.dayNotes), picked: browser.picked, pointed: browser.pointed, isLive: isLive,
            range: browser.range, level: { dictation?.level ?? 0 }, onPick: browser.pick,
            onPoint: { if browser.pointed != $0 { browser.pointed = $0 } }, onRange: browser.select)
        .frame(height: lineHeight)
    }

    /// "12:40 – 16:10 · 3 notes", with a quiet way back to the whole day.
    private var rangeSummary: some View {
        let count = browser.ranged.count
        let notes = count == 1 ? "1 note" : "\(count) notes"
        let text = "\(DayLine.clock(browser.range?.start ?? 0)) – \(DayLine.clock(browser.range?.end ?? 0)) · \(notes)"
        return ZStack {
            Text(text)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Theme.secondaryText)
            HStack {
                Spacer()
                Button("Show all", action: browser.showAll)
                    .buttonStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 6)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(text)
        .transition(.opacity)
    }

    /// Talking in this window, up to the last word.
    private var isLive: Bool {
        guard let dictation, dictation.isInWindow else { return false }
        return dictation.phase.isActive || dictation.phase == .finishing
    }

    @ViewBuilder private var caption: some View {
        ZStack(alignment: .top) {
            if let words {
                Text(words)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.text)
                    // One line of what you just said reads calmer than two that jump.
                    .lineLimit(isLive ? 1 : 2)
                    .truncationMode(.head)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 22)
                    .frame(maxWidth: .infinity)
                    .transition(.opacity)
            } else {
                hours.transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.3), value: words == nil)
    }

    private var words: String? {
        guard let dictation, dictation.isInWindow else { return nil }
        switch dictation.phase {
        case .idle: return nil
        case .waking, .listening, .paused, .finishing:
            return dictation.problem ?? (dictation.transcript.isEmpty ? "Listening" : dictation.transcript)
        case .finished(let message), .failed(let message): return message
        }
    }

    private var hours: some View {
        HStack {
            let labels = DayShape(items: browser.dayNotes).labels
            ForEach(labels, id: \.self) { hour in
                Text(Self.name(of: hour))
                if hour != labels.last { Spacer() }
            }
        }
        .font(.system(size: 12).monospacedDigit())
        .foregroundStyle(Theme.secondaryText)
        .padding(.horizontal, 22)
        .accessibilityHidden(true)
    }

    /// "8:00" or "8 AM", as the Mac writes it.
    private static func name(of hour: Int) -> String {
        let day = Calendar.current.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let time = Calendar.current.date(byAdding: .hour, value: hour, to: day) ?? day
        let text = time.formatted(date: .omitted, time: .shortened)
        return text.contains(where: \.isLetter) ? time.formatted(.dateTime.hour()) : text
    }

    private func arrow(_ title: String, _ systemImage: String, to day: Date?) -> some View {
        IconButton(title: title, systemImage: systemImage) { browser.show(day) }
            .disabled(day == nil)
            .opacity(day == nil ? 0.3 : 1)
    }
}

private struct TalkButtons: View {
    let store: DictationStore
    let onStart: () -> Void

    var body: some View {
        if isTalking || (store.isInWindow && store.phase == .finishing) {
            IconButton(title: "Cancel", systemImage: "xmark") { store.cancel() }
            AccentPill(title: store.doneTitle, isBusy: store.phase == .finishing) {
                Task { await store.finish() }
            }
        } else {
            // Busy while the notch is listening.
            AccentPill(title: "Talk", isBusy: store.phase != .idle) {
                onStart()
                Task { await store.start(inWindow: true) }
            }
        }
    }

    private var isTalking: Bool { store.isInWindow && store.phase.isActive }
}
