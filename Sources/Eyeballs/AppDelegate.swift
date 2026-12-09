import AppKit
import EyeballsKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let eyes = EyesView()
    private var timer: Timer?
    private var lastMove = Date()
    private var isFast = false
    private var moods = MoodEngine()
    private var blinker = Blinker()
    private var poses = EyePoses.open
    /// The last place a mood sent the pupils, how much of it is showing, and when it began.
    private var gazeStyle = GazeStyle.follow
    private var gazeAmount: CGFloat = 0
    private var gazeStart: TimeInterval = 0
    private var lastTick: TimeInterval?
    private let loginItem = NSMenuItem(title: "Abrir al iniciar sesión", action: #selector(toggleLogin), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        // A new item goes to the far left of the others, where a MacBook's notch can hide it.
        // Until the user drags it somewhere, ask for a place near the clock instead.
        let positionKey = "NSStatusItem Preferred Position Eyeballs"
        if UserDefaults.standard.object(forKey: positionKey) == nil {
            UserDefaults.standard.set(220, forKey: positionKey)
        }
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
        // EYEBALLS_REPORT=1 prints where the eyes landed, to check a build without looking at the screen.
        if ProcessInfo.processInfo.environment["EYEBALLS_REPORT"] != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                let window = self?.statusItem?.button?.window
                let screen = window?.screen
                print("eyes:", window?.frame ?? .zero, "visible:", window?.occlusionState.contains(.visible) ?? false)
                print("screen:", screen?.frame ?? .zero, "notch left:", screen?.auxiliaryTopLeftArea ?? .zero,
                      "right:", screen?.auxiliaryTopRightArea ?? .zero)
                exit(0)
            }
        }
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

    /// Reads the pointer 60 times a second while it moves or the eyes
    /// animate, and 8 times a second after two seconds of rest. `NSEvent.mouseLocation` needs no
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
        let now = ProcessInfo.processInfo.systemUptime
        let pointer = NSEvent.mouseLocation
        // A long gap (the Mac slept) must not turn into one huge animation step.
        let dt = min(now - (lastTick ?? now), 0.1)
        lastTick = now

        let mood = moods.update(pointer: pointer, eyes: eyes.centerOnScreen ?? pointer, now: now)
        poses = poses.approaching(mood.poses, dt: dt)
        var shown = poses
        if mood == .asleep || mood == .winking {
            blinker.rest(at: now)
        } else {
            shown = poses.blinking(blinker.closure(at: now))
        }

        // Ease the pupils toward wherever the mood sends them, and back to the pointer after.
        if mood.gaze != .follow, mood.gaze != gazeStyle || gazeAmount == 0 {
            gazeStyle = mood.gaze
            gazeStart = now
        }
        let target: CGFloat = mood.gaze == .follow ? 0 : 1
        gazeAmount += (target - gazeAmount) * CGFloat(1 - exp(-dt / 0.15))
        if abs(target - gazeAmount) < 0.01 { gazeAmount = target }

        let changed = eyes.show(
            pointer: pointer, poses: shown,
            style: gazeStyle, styleAmount: gazeAmount, styleElapsed: now - gazeStart)
        if changed || blinker.isBlinking || poses != mood.poses || gazeAmount != target {
            lastMove = Date()
            setRate(fast: true)
        } else if isFast, Date().timeIntervalSince(lastMove) > 2 {
            setRate(fast: false)
        }
    }

    // MARK: Open at login

    /// A click on the eyes opens the menu: they wink back.
    func menuWillOpen(_ menu: NSMenu) {
        moods.wink(now: ProcessInfo.processInfo.systemUptime)
        setRate(fast: true)
    }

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
