import AppIntents
import SwiftUI
import WidgetKit

@main
struct IslandBundle: WidgetBundle {
    var body: some Widget {
        TalkIsland()
        TalkControl()
    }
}

/// The Talk button for the Action Button, Control Center and the Lock Screen.
struct TalkControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.albsramos.dito.phone.talk") {
            ControlWidgetButton(action: TalkIntent()) { Label("Talk", systemImage: "waveform") }
        }
        .displayName("Talk")
        .description("Start a dictation, or finish the one that's running.")
    }
}
