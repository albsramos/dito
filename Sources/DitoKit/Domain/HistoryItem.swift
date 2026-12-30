import Foundation

public struct HistoryItem: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let text: String
    public let createdAt: Date
    public let mode: DictationMode
    public var isPinned: Bool
    /// See `VoiceShape`. Notes from before 0.3.0 don't have it.
    public let voice: [Int]?

    public init(
        id: UUID = UUID(), text: String, createdAt: Date = Date(), mode: DictationMode, isPinned: Bool = false,
        voice: [Int]? = nil
    ) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
        self.mode = mode
        self.isPinned = isPinned
        self.voice = voice
    }
}
