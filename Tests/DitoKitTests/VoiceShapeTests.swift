import Foundation
import Testing
@testable import DitoKit

struct VoiceShapeTests {
    @Test func hasOneNumberPerHalfSecondUpToTheLimit() {
        let second = [Float](repeating: 0.1, count: 16_000)
        #expect(VoiceShape.measure(second + second + second, rate: 16_000).count == 6)
        #expect(VoiceShape.measure([Float](repeating: 0.1, count: 16_000 * 60), rate: 16_000).count == VoiceShape.slots)
        #expect(VoiceShape.measure([], rate: 16_000).isEmpty)
    }

    @Test func followsTheVoice() {
        let quiet = [Float](repeating: 0, count: 16_000), loud = [Float](repeating: 0.3, count: 16_000)
        let shape = VoiceShape.measure(quiet + loud, rate: 16_000)
        #expect(shape == [0, 0, 100, 100])
        #expect(VoiceShape.height(at: 14.0 / 24, in: shape) > 0.99)
        #expect(VoiceShape.height(at: 0.1, in: shape) == 0)
        #expect(VoiceShape.height(at: 0.9, in: shape) == 0)
        #expect(VoiceShape.height(at: 0, in: [100, 100, 100]) == 0)
    }

    @Test func olderNotesOpenAndGetASketch() throws {
        let json = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","text":"call the dentist","createdAt":0,"mode":"note","isPinned":false}"#
        let item = try JSONDecoder().decode(HistoryItem.self, from: Data(json.utf8))
        #expect(item.voice == nil)
        let sketch = VoiceShape.sketch(from: item.text)
        #expect(sketch.count == 3 && sketch.allSatisfy { (30..<90).contains($0) })
        #expect(sketch == VoiceShape.sketch(from: item.text))
    }
}
