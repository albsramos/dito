import AppKit
import AVFoundation
import SwiftUI
import Testing
@testable import DitoKit

/// Films History's drag-to-select range when DITO_RANGE_FILM names a folder.
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["DITO_RANGE_FILM"] != nil), .serialized)
struct RangeFilmTests {
    @Test func filmsTheFrostedLens() async throws {
        let folder = URL(filePath: ProcessInfo.processInfo.environment["DITO_RANGE_FILM"]!)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let frames = folder.appending(path: "frames")
        try FileManager.default.createDirectory(at: frames, withIntermediateDirectories: true)

        let history = try makeHistory()
        let models = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        let dictation = DictationStore(
            recorder: FakeRecorder(), transcriber: FakeTranscriber(.success("Ready.")), inserter: FakeInserter(),
            models: models, history: history,
            timing: .init(wake: .milliseconds(50), preview: .milliseconds(50), message: .seconds(1)))
        let state = MainViewState(defaults: temporaryDefaults())
        state.choose(.dark)
        let view = MainView(
            state: state, dictation: dictation, models: models, history: history,
            shortcuts: ShortcutStore(defaults: temporaryDefaults()),
            updates: UpdateStore(checker: FakeUpdateChecker(newest: .success(nil)), current: AppVersion("0.4.0")!),
            uninstall: UninstallStore(remover: FakeRemover(), models: models, history: history),
            permissions: PermissionStore(manager: FakePermissions(statuses: [.accessibility: .allowed])),
            onCopy: { _ in })
        let size = CGSize(width: 1100, height: 720)
        // CI Macs often reduce motion, which freezes the wave. The film should still show the live line.
        let filmed = view.background(Theme.background).environment(\._accessibilityReduceMotion, false)
        let window = makeWindow(filmed, size: size, scheme: .dark)
        try await Task.sleep(for: .milliseconds(700))

        var film = Film(window: window, folder: frames)
        try await film.hold(seconds: 1.6)
        try film.still(folder.appending(path: "history-range-before.png"))
        let before = try Data(contentsOf: folder.appending(path: "history-range-before.png"))

        let line = dayLine(in: size)
        let start = CGPoint(x: line.x(12 + 40.0 / 60), y: line.midY)
        let end = CGPoint(x: line.x(16 + 10.0 / 60), y: line.midY)
        try await film.drag(from: start, to: end, seconds: 2.4, captureMid: folder.appending(path: "history-range-mid-drag.png"))
        try await film.hold(seconds: 1.2)
        try film.still(folder.appending(path: "history-range-settled.png"))
        let settled = try Data(contentsOf: folder.appending(path: "history-range-settled.png"))
        #expect(settled != before)

        let grown = CGPoint(x: line.x(16 + 40.0 / 60), y: line.midY)
        try await film.drag(from: end, to: grown, seconds: 1.4)
        try await film.hold(seconds: 0.6)
        let back = CGPoint(x: line.x(16 + 10.0 / 60), y: line.midY)
        try await film.drag(from: grown, to: back, seconds: 1.2)
        try await film.hold(seconds: 0.5)

        let shift = line.x(16 + 10.0 / 60) - line.x(15 + 40.0 / 60)
        let body = CGPoint(x: (start.x + end.x) / 2, y: line.midY)
        try await film.drag(from: body, to: CGPoint(x: body.x - shift, y: body.y), seconds: 1.3)
        try await film.hold(seconds: 0.5)
        try await film.drag(from: CGPoint(x: body.x - shift, y: body.y), to: body, seconds: 1.3)
        try await film.hold(seconds: 1.4)
        try film.still(folder.appending(path: "history-range-settled.png"))

        film.click(CGPoint(x: size.width - 52, y: line.showAllY))
        try await film.hold(seconds: 1.6)
        try film.still(folder.appending(path: "history-range-after-show-all.png"))
        try await film.hold(seconds: 1.0)

        try film.writeMovie(to: folder.appending(path: "history-range-flow.mp4"))
        try? FileManager.default.removeItem(at: frames)
        window.orderOut(nil)
        #expect(film.frameCount > 200)
        let after = try Data(contentsOf: folder.appending(path: "history-range-after-show-all.png"))
        #expect(after != settled)
    }

    /// Eight notes across the day. 12:40–16:10 holds the three in the middle.
    private func makeHistory() throws -> HistoryStore {
        let today = Calendar.current.startOfDay(for: Date())
        func note(_ hour: Double, _ text: String) -> HistoryItem {
            HistoryItem(text: text, createdAt: today.addingTimeInterval(hour * 3600))
        }
        let items = [
            note(18.6, "Send the Friday recap before people leave."),
            note(17.1, "Book the room for Thursday's review."),
            note(15.7, "Ask who signs off on the production week."),
            note(14.2, "Call about the release moving to Monday."),
            note(12.9, "Start the mock-up before any of the code."),
            note(11.1, "Move the dentist to the afternoon."),
            note(9.8, "Running ten minutes late, start without me."),
            note(8.5, "Buy oat milk and something green."),
        ]
        let file = temporaryFile()
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(items).write(to: file)
        return HistoryStore(file: file, defaults: temporaryDefaults())
    }

    private func dayLine(in size: CGSize) -> DayLinePlace {
        let sidebar = 208.0
        let pane = size.width - sidebar - 1
        let lineHeight = min(230, max(116, size.height * 0.17))
        let top = 48.0
        return DayLinePlace(
            left: sidebar + 22, width: pane - 44, top: top, height: lineHeight,
            showAllY: top + lineHeight + 24 + 14)
    }

    private func makeWindow(_ view: some View, size: CGSize, scheme: ColorScheme) -> NSWindow {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps: true)
        let window = KeyWindow(
            contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        window.contentView = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(window.contentView)
        return window
    }
}

/// Borderless windows refuse to become key, and SwiftUI drags never start without that.
private final class KeyWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

private struct DayLinePlace {
    let left: Double
    let width: Double
    let top: Double
    let height: Double
    let showAllY: Double
    var midY: Double { top + height / 2 }

    /// Hours 8 to 20, matching a day whose notes sit inside that span.
    func x(_ hour: Double) -> Double { left + (hour - 8) / 12 * width }
}

@MainActor
private struct Film {
    let window: NSWindow
    let folder: URL
    private(set) var frameCount = 0
    private let fps = 30.0

    init(window: NSWindow, folder: URL) {
        self.window = window
        self.folder = folder
    }

    mutating func hold(seconds: Double) async throws {
        let steps = max(1, Int((seconds * fps).rounded()))
        for _ in 0..<steps {
            try snap()
            try await Task.sleep(for: .milliseconds(Int(1000 / fps)))
        }
    }

    mutating func drag(from: CGPoint, to: CGPoint, seconds: Double, captureMid: URL? = nil) async throws {
        send(.leftMouseDown, at: from)
        try snap()
        let steps = max(8, Int((seconds * fps).rounded()))
        for step in 1...steps {
            let t = Double(step) / Double(steps)
            let point = CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t)
            send(.leftMouseDragged, at: point)
            try snap()
            if step == steps / 2, let captureMid { try still(captureMid) }
            try await Task.sleep(for: .milliseconds(Int(1000 / fps)))
        }
        send(.leftMouseUp, at: to)
        try snap()
    }

    func click(_ point: CGPoint) {
        send(.leftMouseDown, at: point)
        send(.leftMouseUp, at: point)
    }

    func still(_ url: URL) throws {
        try png().write(to: url)
    }

    mutating func snap() throws {
        try png().write(to: folder.appending(path: String(format: "frame-%04d.png", frameCount)))
        frameCount += 1
    }

    func writeMovie(to url: URL) throws {
        try? FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(window.frame.width),
            AVVideoHeightKey: Int(window.frame.height),
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
                kCVPixelBufferWidthKey as String: Int(window.frame.width),
                kCVPixelBufferHeightKey as String: Int(window.frame.height),
            ])
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)
        for index in 0..<frameCount {
            while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.01) }
            let image = NSImage(contentsOf: folder.appending(path: String(format: "frame-%04d.png", index)))
            let buffer = try pixelBuffer(from: image)
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(index), timescale: 30))
        }
        input.markAsFinished()
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        done.wait()
        if writer.status != .completed { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }

    private func png() throws -> Data {
        let view = try #require(window.contentView)
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return try #require(bitmap.representation(using: .png, properties: [:]))
    }

    private func send(_ type: NSEvent.EventType, at point: CGPoint) {
        // Film points are top-left; AppKit wants them from the bottom of the content view.
        let contentHeight = window.contentView?.bounds.height ?? window.frame.height
        let place = CGPoint(x: point.x, y: contentHeight - point.y)
        guard let event = NSEvent.mouseEvent(
            with: type, location: place, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1,
            pressure: type == .leftMouseUp ? 0 : 1)
        else { return }
        NSApp.sendEvent(event)
        window.sendEvent(event)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.001))
    }

    private func pixelBuffer(from image: NSImage?) throws -> CVPixelBuffer {
        var buffer: CVPixelBuffer?
        let width = Int(window.frame.width), height = Int(window.frame.height)
        CVPixelBufferCreate(
            kCFAllocatorDefault, width, height, kCVPixelFormatType_32ARGB,
            [kCVPixelBufferCGImageCompatibilityKey: true, kCVPixelBufferCGBitmapContextCompatibilityKey: true] as CFDictionary,
            &buffer)
        let pixel = try #require(buffer)
        CVPixelBufferLockBaseAddress(pixel, [])
        defer { CVPixelBufferUnlockBaseAddress(pixel, []) }
        let context = try #require(CGContext(
            data: CVPixelBufferGetBaseAddress(pixel), width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(pixel), space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue))
        if let cgImage = image?.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return pixel
    }
}
