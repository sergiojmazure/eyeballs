import AppKit

/// EYEBALLS_SELFTEST=1: sends the eyes a click, a right click, a Control-click, a long press and
/// a scroll, through their own window, and prints what each one did. It checks that gestures
/// reach the eyes and that the menu still opens, without touching the real pointer.
/// The menu flashes open three times while it runs.
extension AppDelegate {
    func runSelfTest() {
        guard let window = eyes.window else {
            print("selftest: the eyes have no window")
            exit(1)
        }
        let place = eyes.convert(CGPoint(x: eyes.bounds.midX, y: eyes.bounds.midY), to: nil)
        func mouse(_ type: NSEvent.EventType, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
            NSEvent.mouseEvent(
                with: type, location: place, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        /// Closes the menu a moment after it opens, so the test can go on.
        func closeMenuSoon() {
            let timer = Timer(timeInterval: 0.3, repeats: false) { _ in
                MainActor.assumeIsolated { self.statusItemMenu?.cancelTrackingWithoutAnimation() }
            }
            RunLoop.main.add(timer, forMode: .common)
        }
        var failures = 0
        func check(_ name: String, _ passed: Bool) {
            print("selftest:", name, passed ? "ok" : "FAILED")
            if !passed { failures += 1 }
        }

        var before = counts
        NSApp.postEvent(mouse(.leftMouseUp), atStart: false)
        window.sendEvent(mouse(.leftMouseDown))
        check("a click plays with the eyes and opens no menu", counts.taps == before.taps + 1 && counts.menus == before.menus)

        before = counts
        closeMenuSoon()
        window.sendEvent(mouse(.rightMouseDown))
        check("a right click opens the menu", counts.menus == before.menus + 1 && counts.taps == before.taps)

        before = counts
        closeMenuSoon()
        NSApp.postEvent(mouse(.leftMouseUp), atStart: false)
        window.sendEvent(mouse(.leftMouseDown, .control))
        check("a Control-click opens the menu", counts.menus == before.menus + 1 && counts.taps == before.taps)

        before = counts
        closeMenuSoon()
        window.sendEvent(mouse(.leftMouseDown))
        check("a long press opens the menu", counts.menus == before.menus + 1 && counts.taps == before.taps)

        before = counts
        if let scroll = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -12, wheel2: 0, wheel3: 0),
           let event = NSEvent(cgEvent: scroll) {
            eyes.scrollWheel(with: event)
        }
        check("the scroll wheel tickles", counts.tickles == before.tickles + 1)

        check("the eyes take drags", !eyes.registeredDraggedTypes.isEmpty)

        showAbout()
        check("the About window opens", about.isVisible)
        about.cancelOperation(nil)
        check("Escape closes the About window", !about.isVisible)
        exit(failures == 0 ? 0 : 1)
    }

    /// EYEBALLS_UPDATETEST=1: looks for an update and presses the button a person would press in each
    /// window Sparkle opens, until the new version replaces this one. For tools/test_update.sh.
    func runUpdateTest() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.updater.check() }
        let timer = Timer(timeInterval: 1, repeats: true) { _ in
            MainActor.assumeIsolated {
                for window in NSApp.windows where window.isVisible {
                    guard let cell = window.defaultButtonCell, cell.isEnabled, let button = cell.controlView as? NSButton else { continue }
                    print("updatetest: «\(window.title)» → «\(button.title)»")
                    fflush(stdout)
                    button.performClick(nil)
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
    }
}
