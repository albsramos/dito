/// Names and terms you use, so an online model spells them your way.
struct Vocabulary: Equatable {
    /// Whisper reads 224 tokens at most. Names and code take about three characters each.
    static let limit = 600

    let words: [String]

    /// One word or phrase between commas or on each line.
    init(_ text: String) {
        var seen: Set<String> = []
        words = text.split { $0 == "," || $0.isNewline }
            .map { String($0.drop(while: \.isWhitespace).reversed().drop(while: \.isWhitespace).reversed()) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    /// The words from the start of the list that Whisper has room for.
    var used: [String] {
        var size = 0
        return Array(words.prefix { word in
            size += word.utf8.count + 2
            return size - 2 <= Self.limit
        })
    }

    var prompt: String? { used.isEmpty ? nil : used.joined(separator: ", ") }

    /// The ones ElevenLabs accepts: short, and without brackets.
    var keyterms: [String] {
        used.filter { word in
            word.count <= 50 && word.split(whereSeparator: \.isWhitespace).count <= 5 && !word.contains { "<>{}[]\\".contains($0) }
        }
    }

    /// Whether a text is made of nothing but these words.
    func covers(_ text: String) -> Bool {
        let known = Set(words.flatMap(Self.pieces))
        return Self.pieces(of: text).allSatisfy(known.contains)
    }

    private static func pieces(of text: String) -> [String] {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}
