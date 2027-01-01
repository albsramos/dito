import Foundation

/// Dictating with a model that runs online: it's asked once, and a model on this device may take over if it doesn't answer.
extension DictationStore {
    /// The one being used, if it's online.
    var provider: Provider? { models.defaultModel?.provider }
    /// Why it isn't ready yet, and what Dito does about it.
    var notice: String? { problem.map { helper == nil ? $0 : "\($0). \(Self.finishingHere)" } }
    static let finishingHere = "Finishing on this \(Device.name)…"

    /// While a model on this Mac finishes, asks the provider once more instead.
    public func retryOnline() async {
        guard phase == .finishing, helper != nil else { return }
        // Whatever the helper still says is for an older session.
        session += 1
        phase = .paused
        await finish()
    }

    /// Asks a model. If it's online and fails, one on this Mac may take over, but only if you turned that on.
    func words(in samples: [Float], with model: SpeechChoice, isCurrent: () -> Bool) async throws -> String {
        do {
            return try await transcriber.transcribe(samples, with: model)
        } catch {
            guard isCurrent(), model.isOnline, let spare = models.fallback else { throw error }
            (problem, helper) = (error.localizedDescription, spare)
            do {
                let text = try await transcriber.transcribe(samples, with: .local(spare))
                if isCurrent() { problem = nil }
                return text
            } catch let second {
                guard isCurrent() else { throw error }
                helper = nil
                if second is DamagedModel { models.discard(spare) }
                throw error
            }
        }
    }

    /// Asks an online model once for everything said before a pause. Asking again meanwhile waits for the same answer.
    func catchUp(with model: SpeechChoice) async {
        guard phase == .paused else { return }
        if let asking { return await asking.value }
        let task = Task { await ask(model) }
        asking = task
        await task.value
        if asking == task { asking = nil }
    }

    /// Before closing a paused dictation. Without an answer the notch stays open, so the recording isn't lost.
    func hasLastWords() async -> Bool {
        // Once a model on this Mac has taken over, the words are already here.
        guard let model = models.defaultModel, model.isOnline, helper == nil || problem != nil else { return true }
        let pause = look
        await catchUp(with: model)
        return problem == nil && pause == look
    }

    /// Carrying on makes the answer about an earlier pause too old.
    func forgetAnswers() {
        look += 1
        asking = nil
        (problem, helper) = (nil, nil)
    }

    private func ask(_ model: SpeechChoice) async {
        let (current, mine) = (session, look)
        func isCurrent() -> Bool { current == session && mine == look && phase == .paused }
        guard isCurrent() else { return }
        (problem, helper) = (nil, nil)
        do {
            let text = try await words(in: recorder.samples(), with: model, isCurrent: isCurrent)
            if isCurrent() { (transcript, problem) = (text, nil) }
        } catch {
            if isCurrent() { problem = error.localizedDescription }
        }
    }
}
