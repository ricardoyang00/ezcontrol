import AppKit

// `EZControl --render-icon <dir>` writes the app icon PNGs (used by scripts/build-app.sh).
if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "--render-icon" {
    do { try IconRenderer.writeIconset(to: URL(fileURLWithPath: CommandLine.arguments[2])); exit(0) }
    catch { FileHandle.standardError.write(Data("\(error)\n".utf8)); exit(1) }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
    withExtendedLifetime(delegate) { app.run() }
}
