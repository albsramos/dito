#if os(macOS)
import SwiftUI

/// The window's background. A little of what's behind it shines through, blurred, unless the Mac is set to reduce
/// transparency.
struct WindowGlass: View {
    @Environment(\.accessibilityReduceTransparency) private var isTransparencyReduced

    var body: some View {
        if isTransparencyReduced {
            Theme.background
        } else {
            BehindWindowBlur().overlay(Theme.background.opacity(0.7))
        }
    }
}

private struct BehindWindowBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
#endif
