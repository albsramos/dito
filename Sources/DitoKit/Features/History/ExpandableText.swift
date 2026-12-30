import SwiftUI

/// Shows the first eight lines, fading out, with a button for the rest. Words you searched for are marked.
struct ExpandableText: View {
    let text: String
    let search: Search
    @State private var fullHeight = 0.0
    @State private var isExpanded = false
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    private let lineHeight = 17.0
    private var shortHeight: Double { lineHeight * 8 }
    /// Hiding only a line or two isn't worth a button.
    private var isLong: Bool { fullHeight > lineHeight * 10 }
    private var isCut: Bool { isLong && !isExpanded }

    var body: some View {
        let excerpt = search.excerpt(of: text)
        VStack(alignment: .leading, spacing: 4) {
            Text(marked(isExpanded ? text : excerpt))
                .font(.system(size: 14))
                .foregroundStyle(Theme.text)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: Double.self) { $0.size.height } action: { fullHeight = $0 }
                .frame(height: isLong ? (isExpanded ? fullHeight : shortHeight) : nil, alignment: .top)
                .mask {
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.45), .init(color: .black.opacity(isCut ? 0 : 1), location: 1)],
                        startPoint: .top, endPoint: .bottom)
                }
            if isLong || excerpt != text { toggle }
        }
    }

    private func marked(_ text: String) -> AttributedString {
        var result = AttributedString()
        var end = text.startIndex
        for range in search.ranges(in: text) {
            result += AttributedString(text[end..<range.lowerBound])
            var match = AttributedString(text[range])
            match.backgroundColor = Theme.highlight
            result += match
            end = range.upperBound
        }
        return result + AttributedString(text[end...])
    }

    private var toggle: some View {
        Button {
            withAnimation(isMotionReduced ? nil : .smooth(duration: 0.4)) { isExpanded.toggle() }
        } label: {
            HStack(spacing: 5) {
                Text(isExpanded ? "Show less" : "Show more")
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.secondaryText)
            .frame(height: 24)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
