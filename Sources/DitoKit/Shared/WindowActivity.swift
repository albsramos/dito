import SwiftUI

extension EnvironmentValues {
    /// False while you use another app. Things that only decorate stop moving then.
    var isWindowActive: Bool {
        #if os(macOS)
        controlActiveState != .inactive
        #else
        scenePhase == .active
        #endif
    }
}
