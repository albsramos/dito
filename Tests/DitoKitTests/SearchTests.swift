import Foundation
import Testing
@testable import DitoKit

struct SearchTests {
    private func found(_ query: String, in text: String) -> [String] { Search(query).ranges(in: text).map { String(text[$0]) } }

    @Test func findsEveryPlace() {
        #expect(found("dog", in: "My Dogs met a dog.") == ["Dog", "dog"])
        #expect(found("pao", in: "Pão de queijo") == ["Pão"])
        #expect(found("cat", in: "My dogs").isEmpty)
        #expect(found("  ", in: "My dogs").isEmpty)
    }

    @Test func needsEveryWordInAnyOrder() {
        #expect(Search("park dog").matches("Take the dogs to the park"))
        #expect(!Search("beach dog").matches("Take the dogs to the park"))
        #expect(found("park dog", in: "Take the dogs to the park") == ["dog", "park"])
        #expect(found("dog dogs", in: "Two dogs") == ["dogs"])
    }

    @Test func longNotesStartNearTheMatch() {
        let long = String(repeating: "word ", count: 200) + "my dog sleeps"
        let excerpt = Search("dog").excerpt(of: long)
        #expect(excerpt.hasPrefix("… word") && excerpt.hasSuffix("my dog sleeps") && excerpt.count < 110)
        #expect(Search("word").excerpt(of: long) == long)
        #expect(Search("").excerpt(of: long) == long)
    }
}
