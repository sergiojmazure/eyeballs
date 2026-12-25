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
    private var timerRate: Pace.Rate?
    private var pace = Pace()
    private var moods = MoodEngine()
    private var blinker = Blinker()
    private var poses = EyePoses.open
    /// Where the mood sends the pupils, and since when.
    private var gazeStyle = GazeStyle.follow
    private var gazeStart: TimeInterval = 0
    private var lastTick: TimeInterval?
    let updater = Updater()
    private(set) lazy var about = AboutWindow(updater: updater)
    private let aboutItem = NSMenuItem(title: "Acerca de Eyeballs", action: #selector(showAbout), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Abrir al iniciar sesión", action: #selector(toggleLogin), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let environment = ProcessInfo.processInfo.environment
        let isCheck = environment["EYEBALLS_SELFTEST"] != nil || environment["EYEBALLS_REPORT"] != nil
        if !isCheck, !becomeTheOnlyCopy() {
            NSApp.terminate(nil)
            return
        }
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
        startTimer()
        updater.onChange = { [weak self] in self?.about.refresh() }
        if !isCheck { updater.start() }
        if environment["EYEBALLS_UPDATETEST"] != nil { runUpdateTest() }
        if environment["EYEBALLS_SELFTEST"] != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.runSelfTest() }
        }
        // EYEBALLS_REPORT=1 prints where the eyes landed, to check a build without looking at the screen.
        if environment["EYEBALLS_REPORT"] != nil {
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

    /// Two copies of the app, say one in each Applications folder, must not put four eyes in the
    /// menu bar. The one opened last stays. Returns false when this copy is the one to go.
    private func becomeTheOnlyCopy() -> Bool {
        guard let id = Bundle.main.bundleIdentifier else { return true }
        func order(_ app: NSRunningApplication) -> (Date, pid_t) { (app.launchDate ?? .distantPast, app.processIdentifier) }
        let me = NSRunningApplication.current
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .filter { $0.processIdentifier != me.processIdentifier && !$0.isTerminated }
        // Both copies apply the same order, so they can never close each other.
        if others.contains(where: { order($0) > order(me) }) { return false }
        for other in others { other.terminate() }
        return true
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        aboutItem.target = self
        menu.addItem(aboutItem)
        menu.addItem(.separator())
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
            wake()
        }
        eyes.onTickle = { [weak self] in
            guard let self else { return }
            counts.tickles += 1
            moods.tickle(now: ProcessInfo.processInfo.systemUptime)
            wake()
        }
        eyes.onTempt = { [weak self] tempted in
            guard let self else { return }
            isTempted = tempted
            moods.tempt(tempted, now: ProcessInfo.processInfo.systemUptime)
            wake()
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

    private func wake() {
        pace.wake(now: ProcessInfo.processInfo.systemUptime)
        startTimer()
    }

    /// Reads the pointer as often as `pace` asks. `NSEvent.mouseLocation` needs no permission,
    /// unlike an event tap.
    private func startTimer() {
        guard timer == nil || pace.rate != timerRate else { return }
        timerRate = pace.rate
        timer?.invalidate()
        let interval = pace.rate.interval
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
        // Without a window there are no eyes to look from, and nothing to draw.
        guard let center = eyes.centerOnScreen else {
            pace.note(step: nil, animating: false, asleep: false, now: now)
            startTimer()
            return
        }

        // A drag that ends, or leaves, without the view hearing of it must not leave the eyes staring.
        if isTempted, NSEvent.pressedMouseButtons == 0 || eyes.frameOnScreen?.insetBy(dx: -6, dy: -6).contains(pointer) != true {
            isTempted = false
            moods.tempt(false, now: now)
        }
        // Like the pointer's place, the modifier keys can be read without any permission.
        let mood = moods.update(
            pointer: pointer, eyes: center, now: now,
            optionHeld: NSEvent.modifierFlags.contains(.option))
        poses = poses.approaching(mood.poses, dt: dt)
        var shown = poses
        // A blink that already began runs to its end, or the lids would jump open.
        if mood.blinks || blinker.isBlinking {
            shown = poses.blinking(blinker.closure(at: now))
        } else {
            blinker.rest(at: now)
        }

        if mood.gaze != gazeStyle {
            gazeStyle = mood.gaze
            gazeStart = now
        }
        let step = eyes.show(
            pointer: pointer, poses: shown, style: gazeStyle, styleElapsed: now - gazeStart, dt: dt,
            lift: Gaze.tremble(amplitude: mood.tremble, elapsed: now), tears: mood.sheddingTears ? now : nil)
        let animating = blinker.isBlinking || poses != mood.poses || eyes.isEasing
            || mood.gaze == .spin || mood.tremble > 0 || mood.sheddingTears
        pace.note(step: step, animating: animating, asleep: mood == .asleep, now: now)
        startTimer()
    }

    // MARK: Menu

    /// The menu opens: the eyes wink.
    func menuWillOpen(_ menu: NSMenu) {
        counts.menus += 1
        moods.wink(now: ProcessInfo.processInfo.systemUptime)
        wake()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        aboutItem.badge = updater.available == nil ? nil : .updates(count: 1)
    }

    @objc func showAbout() { about.open() }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            // Switched off in System Settings: only the user can switch it back on, and there.
            case .requiresApproval: break
            default: try service.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "No se pudo cambiar «Abrir al iniciar sesión»"
            alert.informativeText = error.localizedDescription
            NSApp.activate()
            alert.runModal()
            return
        }
        guard service.status == .requiresApproval else { return }
        let alert = NSAlert()
        alert.messageText = "macOS tiene desactivado el inicio de Eyeballs"
        alert.informativeText = "Actívalo en Ajustes del Sistema › General › Ítems de inicio y extensiones."
        alert.addButton(withTitle: "Abrir Ajustes")
        alert.addButton(withTitle: "Cancelar")
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn { SMAppService.openSystemSettingsLoginItems() }
    }
}
