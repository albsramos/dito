@preconcurrency import AVFoundation

/// Records the mic into memory. Audio is never written to disk.
public final class MicRecorder: AudioRecording, @unchecked Sendable {
    public enum Failure: LocalizedError {
        case noMicrophone
        public var errorDescription: String? { "No microphone found" }
    }

    private let lock = NSLock()
    private var recorded: [Float] = []
    private var currentLevel: Float = 0
    private var engine: AVAudioEngine?

    public init() {}

    public var level: Float { lock.withLock { currentLevel } }

    public func requestPermission() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .audio)
    }

    public func start() throws {
        _ = stop()
        try listen()
    }

    public func pause() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        lock.withLock { currentLevel = 0 }
    }

    public func resume() throws {
        pause()
        try listen()
    }

    private func listen() throws {
        #if os(iOS)
        try AVAudioSession.sharedInstance().setCategory(.record)
        try AVAudioSession.sharedInstance().setActive(true)
        #endif
        // A new engine each time picks up whichever mic is selected now.
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.channelCount > 0, let converter = SampleConverter(from: format) else { throw Failure.noMicrophone }
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.append(converter.convert(buffer))
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            throw error
        }
        self.engine = engine
    }

    public func samples() -> [Float] { lock.withLock { recorded } }

    public func stop() -> [Float] {
        #if os(iOS)
        let isOpen = engine != nil || !samples().isEmpty
        #endif
        pause()
        #if os(iOS)
        // Lets music and podcasts carry on.
        if isOpen {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        #endif
        return lock.withLock {
            defer { recorded = [] }
            return recorded
        }
    }

    private func append(_ samples: [Float]) {
        let level = Self.loudness(of: samples)
        lock.withLock {
            recorded += samples
            currentLevel = level
        }
    }

    /// Maps quiet room noise to 0 and close, clear speech to about 1.
    static func loudness(of samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        let power = samples.reduce(0) { $0 + $1 * $1 } / Float(samples.count)
        let decibels = 10 * log10(max(power, 1e-10))
        return min(1, max(0, (decibels + 50) / 35))
    }
}
