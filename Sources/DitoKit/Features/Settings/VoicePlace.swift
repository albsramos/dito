#if os(macOS)
import SwiftUI

/// Says where your voice goes with the model you use.
struct VoicePlace: View {
    let provider: Provider?
    /// The model on this Mac that may take over.
    let fallback: SpeechModel?

    var body: some View {
        HStack(spacing: 18) {
            MacPicture()
            VStack(alignment: .leading, spacing: 5) {
                Text(provider.map { "Your voice goes to \($0.name)" } ?? "Your voice stays on this Mac")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(caption)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                PlaceBadge(provider: provider).padding(.top, 3)
            }
            Spacer(minLength: 0)
        }
    }

    private var caption: String {
        guard let provider else { return "Dito only goes online when you download a model, connect a provider or check for updates." }
        let help = fallback.map { " If that fails, \($0.title) finishes on this Mac." } ?? ""
        return "\(provider.title) gets each recording when you finish or pause. Dito keeps no audio.\(help)"
    }
}

/// Green if your voice stays here, amber if it leaves.
struct PlaceBadge: View {
    let provider: Provider?

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: provider == nil ? "lock.fill" : "arrow.up").font(.system(size: 9, weight: .bold))
            Text(provider.map { "Audio goes to \($0.name)" } ?? "Stays on this Mac").font(.system(size: 12, weight: .medium))
        }
        .lineLimit(1)
        .fixedSize()
        .foregroundStyle(provider == nil ? Theme.Place.stays : Theme.Place.leaves)
        .padding(.horizontal, 8)
        .frame(height: 22)
        .background(provider == nil ? Theme.Place.staysFill : Theme.Place.leavesFill, in: .capsule)
        .overlay { Capsule().strokeBorder(provider == nil ? Theme.Place.staysBorder : Theme.Place.leavesBorder) }
        .accessibilityElement(children: .combine)
    }
}

/// A Mac with the wave inside it, going nowhere.
private struct MacPicture: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { context, size in
            WaveThreads(
                left: 6, width: size.width - 12, centre: size.height / 2, height: size.height * 0.28, lineWidth: 1.4,
                rings: 5, glow: 0.4, isOnLight: scheme == .light
            ).draw(in: &context, time: 4)
        }
        .frame(width: 124, height: 78)
        .overlay {
            UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 3, bottomTrailingRadius: 3, topTrailingRadius: 9)
                .strokeBorder(Theme.secondaryText, lineWidth: 2)
        }
        .accessibilityHidden(true)
    }
}
#endif
