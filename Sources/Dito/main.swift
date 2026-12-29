import AppKit
import DitoKit

if CommandLine.arguments.contains("--transcribe") {
    Task { exit(await TranscribeCommand.run(arguments: CommandLine.arguments)) }
    dispatchMain()
} else {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
