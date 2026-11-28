import AppKit
import EZControlCore

// `EZControl --render-icon <dir>` writes the app icon PNGs (used by scripts/build-app.sh).
if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "--render-icon" {
    do { try IconRenderer.writeIconset(to: URL(fileURLWithPath: CommandLine.arguments[2])); exit(0) }
    catch { FileHandle.standardError.write(Data("\(error)\n".utf8)); exit(1) }
}

// `EZControl --render-logo <file.png> light|dark` writes one 1024 px logo (docs, previews).
if CommandLine.arguments.count == 4, CommandLine.arguments[1] == "--render-logo",
   let theme = ResolvedTheme(rawValue: CommandLine.arguments[3]),
   let img = IconRenderer.cgImage(pixels: 1024, theme: theme),
   let png = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:]) {
    do { try png.write(to: URL(fileURLWithPath: CommandLine.arguments[2])); exit(0) }
    catch { FileHandle.standardError.write(Data("\(error)\n".utf8)); exit(1) }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
    withExtendedLifetime(delegate) { app.run() }
}
