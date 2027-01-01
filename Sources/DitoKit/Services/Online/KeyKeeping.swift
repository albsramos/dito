/// Where the providers' keys are kept.
protocol KeyKeeping: Sendable {
    /// Doesn't read the key, so macOS never has to ask.
    func isSaved(_ provider: Provider) -> Bool
    func read(_ provider: Provider) -> String?
    func save(_ key: String, for provider: Provider) throws
    /// Does nothing if there's no key.
    func remove(_ provider: Provider) throws
}
