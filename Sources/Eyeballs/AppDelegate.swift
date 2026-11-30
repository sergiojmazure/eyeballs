import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let eyes = EyesView()
    private var timer: Timer?
    private var lastMove = Date()
    private var isFast = false
    private let loginItem = NSMenuItem(title: "Abrir al iniciar sesión", action: #selector(toggleLogin), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: eyes.geometry.width + 10)
        item.autosaveName = "Eyeballs"
        if let button = item.button {
            eyes.frame = button.bounds
            eyes.autoresizingMask = [.width, .height]
            button.addSubview(eyes)
            button.setAccessibilityLabel("Eyeballs")
        }
        item.menu = makeMenu()
        statusItem = item
        setRate(fast: true)
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Salir de Eyeballs", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        return menu
    }

    // MARK: Following the pointer

    /// Reads the pointer 60 times a second while it moves, and 8 times a
    /// second after two seconds of rest. `NSEvent.mouseLocation` needs no
    /// permission, unlike an event tap.
    private func setRate(fast: Bool) {
        guard timer == nil || fast != isFast else { return }
        isFast = fast
        timer?.invalidate()
        let interval = fast ? 1.0 / 60 : 1.0 / 8
        let new = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        new.tolerance = interval / 4
        // .common keeps the eyes moving while a menu is open.
        RunLoop.main.add(new, forMode: .common)
        timer = new
    }

    private func tick() {
        if eyes.look(at: NSEvent.mouseLocation) {
            lastMove = Date()
            setRate(fast: true)
        } else if isFast, Date().timeIntervalSince(lastMove) > 2 {
            setRate(fast: false)
        }
    }

    // MARK: Open at login

    func menuNeedsUpdate(_ menu: NSMenu) {
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            let alert = NSAlert()
            alert.messageText = "No se pudo cambiar «Abrir al iniciar sesión»"
            alert.informativeText = error.localizedDescription
            NSApp.activate()
            alert.runModal()
        }
    }
}
