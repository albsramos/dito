import Foundation

/// Finds what you typed in a note. Every word has to be there, in any order. Capitals and accents don't matter.
struct Search: Equatable {
    let words: [String]

    init(_ query: String) {
        words = query.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    var isEmpty: Bool { words.isEmpty }

    func matches(_ text: String) -> Bool { words.allSatisfy { text.localizedStandardContains($0) } }

    /// Every place a word was found, in order and without overlaps.
    func ranges(in text: String) -> [Range<String.Index>] {
        var found: [Range<String.Index>] = []
        for word in words {
            var rest = text.startIndex..<text.endIndex
            while let range = text.range(
                of: word, options: [.caseInsensitive, .diacriticInsensitive], range: rest, locale: .current), !range.isEmpty {
                found.append(range)
                rest = range.upperBound..<text.endIndex
            }
        }
        return found.sorted { $0.lowerBound < $1.lowerBound }.reduce(into: []) { merged, range in
            if let last = merged.last, range.lowerBound < last.upperBound {
                merged[merged.count - 1] = last.lowerBound..<max(last.upperBound, range.upperBound)
            } else {
                merged.append(range)
            }
        }
    }

    /// The note from shortly before the first match, if that's too far down to see. Otherwise all of it.
    func excerpt(of text: String) -> String {
        guard let first = ranges(in: text).first, text.distance(from: text.startIndex, to: first.lowerBound) > 400 else { return text }
        let near = text.index(first.lowerBound, offsetBy: -80)
        let start = text[near..<first.lowerBound].firstIndex(where: \.isWhitespace).map(text.index(after:)) ?? near
        return "… " + text[start...]
    }
}
