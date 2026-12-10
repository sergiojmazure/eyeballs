import AppKit
import EyeballsKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    let eyes = EyesView()
    private lazy var menu = makeMenu()
    var statusItemMenu: NSMenu? { menu }
    private var isTempted = false
    /// How many gestures arrived, for the self-test.
    var counts = (taps: 0, menus: 0, tickles: 0)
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
            // The view takes the mouse. This is for VoiceOver, which presses the button itself.
            button.target = self
            button.action = #selector(openMenu)
        }
        statusItem = item
        connectGestures()
        setRate(fast: true)
        if ProcessInfo.processInfo.environment["EYEBALLS_SELFTEST"] != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.runSelfTest() }
        }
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

    // MARK: Playing with the eyes

    /// A click, the scroll wheel and a drag over the eyes go to the mood engine. The menu opens
    /// with a right click, a Control-click or a long press.
    private func connectGestures() {
        eyes.onTap = { [weak self] in
            guard let self else { return }
            counts.taps += 1
            moods.tap(now: ProcessInfo.processInfo.systemUptime)
            setRate(fast: true)
        }
        eyes.onTickle = { [weak self] in
            guard let self else { return }
            counts.tickles += 1
            moods.tickle(now: ProcessInfo.processInfo.systemUptime)
            setRate(fast: true)
        }
        eyes.onTempt = { [weak self] tempted in
            guard let self else { return }
            isTempted = tempted
            moods.tempt(tempted, now: ProcessInfo.processInfo.systemUptime)
            setRate(fast: true)
        }
        eyes.onMenu = { [weak self] in self?.openMenu() }
    }

    /// Shows the menu under the eyes. The item only has a menu while it is open, so that a plain
    /// click reaches the eyes instead.
    @objc private func openMenu() {
        guard let item = statusItem, item.menu == nil else { return }
        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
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

        // A drag that ends, or leaves, without the view hearing of it must not leave the eyes staring.
        if isTempted, NSEvent.pressedMouseButtons == 0 || eyes.frameOnScreen?.insetBy(dx: -6, dy: -6).contains(pointer) != true {
            isTempted = false
            moods.tempt(false, now: now)
        }
        // Like the pointer's place, the modifier keys can be read without any permission.
        let mood = moods.update(
            pointer: pointer, eyes: eyes.centerOnScreen ?? pointer, now: now,
            optionHeld: NSEvent.modifierFlags.contains(.option))
        poses = poses.approaching(mood.poses, dt: dt)
        var shown = poses
        if mood.blinks {
            shown = poses.blinking(blinker.closure(at: now))
        } else {
            blinker.rest(at: now)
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
            style: gazeStyle, styleAmount: gazeAmount, styleElapsed: now - gazeStart,
            lift: Gaze.tremble(amplitude: mood.tremble, elapsed: now), tears: mood.sheddingTears ? now : nil)
        if changed || blinker.isBlinking || poses != mood.poses || gazeAmount != target {
            lastMove = Date()
            setRate(fast: true)
        } else if isFast, Date().timeIntervalSince(lastMove) > 2 {
            setRate(fast: false)
        }
    }

    // MARK: Menu

    /// The menu opens: the eyes wink.
    func menuWillOpen(_ menu: NSMenu) {
        counts.menus += 1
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
