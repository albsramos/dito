import Foundation
import Testing
@testable import DitoKit

struct ModelIntegrityTests {
    // SHA-256 of "abc".
    private let files = [
        "Encoder.mlmodelc/weights/weight.bin": "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
        "vocab.json": "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
    ]
    private let folder = temporaryFile().deletingLastPathComponent()

    init() throws { for path in files.keys { try write("abc", to: path) } }

    private func write(_ text: String, to path: String) throws {
        let file = folder.appending(path: path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }

    @Test func acceptsTheRightFiles() throws {
        // Files outside the model aren't loaded, so they don't matter.
        try write("hello", to: "README.md")
        #expect(try ModelIntegrity.isIntact(folder, files: files))
    }

    @Test func refusesAChangedFile() throws {
        try write("abd", to: "Encoder.mlmodelc/weights/weight.bin")
        #expect(try !ModelIntegrity.isIntact(folder, files: files))
    }

    @Test func refusesAMissingFile() throws {
        try FileManager.default.removeItem(at: folder.appending(path: "vocab.json"))
        #expect(try !ModelIntegrity.isIntact(folder, files: files))
    }

    @Test(arguments: ["Encoder.mlmodelc/extra.mil", "CtcHead.mlmodelc/model.mil"])
    func refusesAnExtraFile(path: String) throws {
        try write("abc", to: path)
        #expect(try !ModelIntegrity.isIntact(folder, files: files))
    }

    @Test(arguments: SpeechModel.allCases)
    func everyModelIsPinned(model: SpeechModel) {
        #expect(model.manifest.revision.count == 40)
        #expect(model.manifest.files.count >= 13)
        #expect(model.manifest.files.values.allSatisfy { $0.count == 64 })
    }
}
