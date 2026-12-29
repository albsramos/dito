import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct TalkIsland: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TalkActivity.self) { context in
            LockScreen(state: context.state)
                .activityBackgroundTint(.black)
                .activitySystemActionForegroundColor(Theme.Notch.text)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Clock(state: state).padding(.leading, 8) }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(state.step.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.Notch.secondaryText)
                        .padding(.trailing, 8)
                }
                DynamicIslandExpandedRegion(.bottom) { Expanded(state: state) }
            } compactLeading: {
                Wave(heights: state.wave, bars: 7, height: 22, barWidth: 2.5, spacing: 1.5).padding(.leading, 4)
            } compactTrailing: {
                Compact(state: state)
            } minimal: {
                Wave(heights: state.wave, bars: 5, height: 18, barWidth: 2.5, spacing: 1.5)
            }
            .keylineTint(Theme.Notch.ripple[0])
        }
    }
}

private struct Expanded: View {
    let state: TalkActivity.ContentState

    var body: some View {
        VStack(spacing: 10) {
            if state.step == .done || state.step == .failed {
                Words(state: state, lines: 3)
                if state.step == .done {
                    Text("Tap to copy").font(.system(size: 14)).foregroundStyle(Theme.Notch.secondaryText)
                }
            } else {
                Wave(heights: state.wave, bars: state.wave.count, height: 34, barWidth: 4, spacing: 5)
                Words(state: state, lines: 2)
                Buttons(state: state)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
    }
}

/// Anyone can see a locked phone, so it shows what Dito is doing but not your words.
private struct LockScreen: View {
    let state: TalkActivity.ContentState

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Clock(state: state)
                Spacer()
                Text(state.step == .done ? "Tap to copy" : state.step.title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.Notch.text)
            }
            if state.step == .failed { Words(state: state, lines: 2) }
            if state.step.isOpen {
                Wave(heights: state.wave, bars: state.wave.count, height: 34, barWidth: 4, spacing: 5)
                Buttons(state: state)
            }
        }
        .padding(16)
    }
}

private struct Words: View {
    let state: TalkActivity.ContentState
    let lines: Int

    var body: some View {
        Text(state.words.isEmpty ? " " : state.words)
            .font(.system(size: 16))
            .foregroundStyle(Theme.Notch.text)
            .multilineTextAlignment(.center)
            .lineLimit(lines)
            // Keeps the newest words when there are too many.
            .truncationMode(state.step == .done ? .tail : .head)
            .contentTransition(.identity)
            .frame(maxWidth: .infinity)
    }
}

private struct Buttons: View {
    let state: TalkActivity.ContentState

    var body: some View {
        HStack(spacing: 10) {
            Button(intent: CancelIntent()) { icon("xmark") }.accessibilityLabel("Cancel")
            Button(intent: PauseIntent()) { icon(state.step == .paused ? "play.fill" : "pause.fill") }
                .accessibilityLabel(state.step == .paused ? "Resume" : "Pause")
            Button(intent: TalkIntent()) {
                Text(state.step == .finishing ? "Finishing" : "Done")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(Theme.accent, in: .capsule)
            }
        }
        .buttonStyle(.plain)
        .disabled(state.step == .finishing)
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Theme.Notch.text)
            .frame(width: 56, height: 40)
            .background(Theme.Notch.selected, in: .capsule)
    }
}

private struct Clock: View {
    let state: TalkActivity.ContentState

    var body: some View {
        if state.step == .listening {
            // iOS counts by itself, without updates from Dito.
            Text(timerInterval: state.startedAt...state.startedAt.addingTimeInterval(8 * 3600), countsDown: false)
                .font(.system(size: 14, weight: .medium).monospacedDigit())
                .foregroundStyle(Theme.Notch.secondaryText)
                .frame(width: 56, alignment: .leading)
        } else {
            Image(systemName: state.step.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Notch.secondaryText)
        }
    }
}

private struct Compact: View {
    let state: TalkActivity.ContentState

    var body: some View {
        if state.step == .listening {
            Text(timerInterval: state.startedAt...state.startedAt.addingTimeInterval(8 * 3600), countsDown: false)
                .font(.system(size: 13, weight: .medium).monospacedDigit())
                .foregroundStyle(Theme.Notch.text)
                .multilineTextAlignment(.trailing)
                // The timer would take all the room it can get.
                .frame(width: 38)
        } else {
            Image(systemName: state.step.symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Notch.text)
        }
    }
}

extension TalkActivity.Step {
    var isOpen: Bool { self == .listening || self == .paused || self == .finishing }

    var title: String {
        switch self {
        case .listening: "Listening"
        case .paused: "Paused"
        case .finishing: "Finishing"
        case .done: "Done"
        case .failed: "Stopped"
        }
    }

    var symbol: String {
        switch self {
        case .listening: "waveform"
        case .paused: "pause.fill"
        case .finishing: "ellipsis"
        case .done: "checkmark"
        case .failed: "exclamationmark"
        }
    }
}
