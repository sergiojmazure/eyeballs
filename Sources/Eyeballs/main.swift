import AppKit

if let folder = ProcessInfo.processInfo.environment["APP_SNAPSHOT"] {
    Snapshot.run(folder: folder)
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// Menu bar only: no Dock icon, no window.
app.setActivationPolicy(.accessory)
app.run()
