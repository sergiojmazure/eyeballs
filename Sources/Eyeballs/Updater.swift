import AppKit
import Sparkle

/// New versions, through Sparkle. Once a day it reads the public list at `SUFeedURL` and offers
/// what is new. This is the only time the app uses the network, and it sends nothing about the user.
final class Updater: NSObject, SPUStandardUserDriverDelegate {
    /// The version waiting for the user, if any.
    private(set) var available: String? {
        didSet { if available != oldValue { onChange?() } }
    }
    var onChange: (() -> Void)?
    private lazy var controller = SPUStandardUpdaterController(
        startingUpdater: false, updaterDelegate: nil, userDriverDelegate: self)

    /// - Parameter available: a version to announce from the start, for the snapshots.
    init(available: String? = nil) { self.available = available }

    /// Starts the daily check.
    func start() { controller.startUpdater() }

    /// The user asked: Sparkle shows what it finds, or that there is nothing new.
    func check() { controller.checkForUpdates(nil) }

    var checksAutomatically: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }

    // MARK: SPUStandardUserDriverDelegate

    /// An app with no Dock icon must not steal the focus to announce a version: Sparkle's window can
    /// open behind the others, so the menu and the About window mention it too.
    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState
    ) {
        available = update.displayVersionString
    }

    func standardUserDriverWillFinishUpdateSession() { available = nil }
}
