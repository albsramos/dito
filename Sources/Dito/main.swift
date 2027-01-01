import AppKit
import DitoKit

if CommandLine.arguments.contains("--transcribe") {
    Task { exit(await TranscribeCommand.run(arguments: CommandLine.arguments)) }
    dispatchMain()
} else if CommandLine.arguments.contains("--connect") {
    Task { exit(await ConnectCommand.run(arguments: CommandLine.arguments)) }
    dispatchMain()
} else {
    // The app always starts on the main thread, but Xcode 27 no longer assumes so here.
    MainActor.assumeIsolated {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        // The app only holds its delegate weakly, so keep it alive until the end.
        withExtendedLifetime(delegate) { app.run() }
    }
}
