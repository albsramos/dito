#if os(iOS)
import UIKit

/// iPhone apps can't type into other apps, so the words go on the clipboard.
public final class PhoneClipboard: TextInserting {
    /// iOS may ignore an app that copies from the background, so those words wait here until Dito is open.
    private var waiting: String?

    public init() {}

    public func rememberTarget() { waiting = nil }

    public func insert(_ text: String) async -> InsertionResult {
        copy(text)
        return .copied
    }

    /// Stays on this iPhone: Universal Clipboard doesn't send it to your other devices.
    public func copy(_ text: String) {
        UIPasteboard.general.setItems([["public.utf8-plain-text": text]], options: [.localOnly: true])
        waiting = UIApplication.shared.applicationState == .active ? nil : text
    }

    /// Call when Dito opens. True if there were words waiting.
    func copyWaiting() -> Bool {
        guard let waiting else { return false }
        copy(waiting)
        return true
    }
}
#endif
