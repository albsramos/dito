#if os(macOS)
import AppKit
import ApplicationServices
import AVFoundation

public struct SystemPermissions: PermissionManaging {
    public init() {}

    public func status(of permission: Permission) -> Permission.Status {
        switch permission {
        case .accessibility: AXIsProcessTrusted() ? .allowed : .denied
        case .microphone:
            switch AVCaptureDevice.authorizationStatus(for: .audio) {
            case .authorized: .allowed
            case .notDetermined: .notAsked
            default: .denied
            }
        }
    }

    public func request(_ permission: Permission) async {
        if permission == .microphone, status(of: permission) == .notAsked {
            _ = await AVCaptureDevice.requestAccess(for: .audio)
            return
        }
        if permission == .accessibility {
            // Asking puts Dito in the list, so there's a switch to turn on.
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": false] as CFDictionary)
        }
        let page = permission == .microphone ? "Privacy_Microphone" : "Privacy_Accessibility"
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(page)") {
            NSWorkspace.shared.open(url)
        }
    }
}
#endif
