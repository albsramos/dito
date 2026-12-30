/// A key combination that works in every app.
public struct Shortcut: Codable, Equatable, Sendable {
    public struct Modifiers: OptionSet, Codable, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let control = Modifiers(rawValue: 1)
        public static let option = Modifiers(rawValue: 2)
        public static let shift = Modifiers(rawValue: 4)
        public static let command = Modifiers(rawValue: 8)
    }

    public let keyCode: Int
    /// What's printed on the key, such as "Space" or "D".
    public let keyName: String
    public let modifiers: Modifiers

    public init(keyCode: Int, keyName: String, modifiers: Modifiers) {
        self.keyCode = keyCode
        self.keyName = keyName
        self.modifiers = modifiers
    }

    public static let optionSpace = Shortcut(keyCode: 49, keyName: "Space", modifiers: .option)
    /// The fn key, by itself. It's the globe key on newer keyboards.
    public static let globe = Shortcut(keyCode: 63, keyName: "fn", modifiers: [])
    public static let escape = Shortcut(keyCode: 53, keyName: "Esc", modifiers: [])

    /// Plain letters, or Shift with a letter, would stop you typing them anywhere.
    public var isUsable: Bool {
        let isFunctionKey = keyName.first == "F" && Int(keyName.dropFirst()) != nil
        return isFunctionKey || self == .globe || !modifiers.isDisjoint(with: [.control, .option, .command])
    }

    /// In words, for VoiceOver: "Option + Space".
    public var title: String { (held.map(\.name) + [keyName]).joined(separator: " + ") }

    /// As printed on the keyboard: "⌥" and "Space".
    public var keys: [String] { held.map(\.symbol) + [keyName] }

    private var held: [(name: String, symbol: String)] {
        let all: [(key: Modifiers, name: String, symbol: String)] = [
            (.control, "Control", "⌃"), (.option, "Option", "⌥"), (.shift, "Shift", "⇧"), (.command, "Command", "⌘"),
        ]
        return all.filter { modifiers.contains($0.key) }.map { ($0.name, $0.symbol) }
    }
}
