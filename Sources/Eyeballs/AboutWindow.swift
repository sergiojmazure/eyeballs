import AppKit

/// «Acerca de Eyeballs»: which version this is, and the button to look for a newer one.
final class AboutWindow: NSWindow {
    private let updater: Updater
    private let status = NSTextField(labelWithString: "")
    private let checkButton = NSButton(title: "", target: nil, action: nil)
    private let automatic = NSButton(checkboxWithTitle: "Buscar automáticamente", target: nil, action: nil)

    init(updater: Updater) {
        self.updater = updater
        super.init(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: true)
        title = "Acerca de Eyeballs"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        // Follows the user to the desktop where they opened the menu.
        collectionBehavior = [.moveToActiveSpace]

        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.setAccessibilityElement(false)
        icon.widthAnchor.constraint(equalToConstant: 96).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 96).isActive = true

        let name = NSTextField(labelWithString: "Eyeballs")
        name.font = .systemFont(ofSize: 22, weight: .semibold)
        let info = Bundle.main.infoDictionary ?? [:]
        let version = NSTextField(labelWithString: "Versión \(info["CFBundleShortVersionString"] as? String ?? "")")
        version.textColor = .secondaryLabelColor
        version.isSelectable = true

        checkButton.target = self
        checkButton.action = #selector(check)
        checkButton.controlSize = .large
        checkButton.keyEquivalent = "\r"
        automatic.target = self
        automatic.action = #selector(toggleAutomatic)

        let site = NSButton(title: "sergio.ec/apps", target: self, action: #selector(openSite))
        site.isBordered = false
        site.contentTintColor = .linkColor
        site.setAccessibilityRole(.link)
        let rights = NSTextField(labelWithString: info["NSHumanReadableCopyright"] as? String ?? "")
        rights.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        rights.textColor = .secondaryLabelColor

        let stack = NSStackView(views: [icon, name, version, status, checkButton, automatic, site, rights])
        stack.orientation = .vertical
        stack.spacing = 8
        stack.setCustomSpacing(2, after: name)
        stack.setCustomSpacing(16, after: version)
        stack.setCustomSpacing(12, after: checkButton)
        stack.setCustomSpacing(20, after: automatic)
        stack.setCustomSpacing(2, after: site)
        stack.edgeInsets = NSEdgeInsets(top: 36, left: 40, bottom: 24, right: 40)
        stack.widthAnchor.constraint(greaterThanOrEqualToConstant: 300).isActive = true
        contentView = stack
        refresh()
    }

    /// Shows the window in front, wherever the user is.
    func open() {
        refresh()
        if !isVisible { center() }
        NSApp.activate()
        makeKeyAndOrderFront(nil)
    }

    /// Matches the words to whether a new version is waiting.
    func refresh() {
        status.stringValue = updater.available.map { "Ya está lista la versión \($0)." } ?? ""
        status.isHidden = updater.available == nil
        checkButton.title = updater.available == nil ? "Buscar actualizaciones…" : "Actualizar…"
        automatic.state = updater.checksAutomatically ? .on : .off
        setContentSize(contentView?.fittingSize ?? .zero)
    }

    @objc private func check() { updater.check() }
    @objc private func toggleAutomatic() { updater.checksAutomatically = automatic.state == .on }
    @objc private func openSite() {
        if let url = URL(string: "https://sergio.ec/apps/") { NSWorkspace.shared.open(url) }
    }

    // The app has no menu bar of its own, so the usual keys to close a window need a hand.
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command, event.charactersIgnoringModifiers == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
