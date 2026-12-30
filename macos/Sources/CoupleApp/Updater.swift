import AppKit
import Foundation
import LittleHeartsCore
import Sparkle

@MainActor
final class AppUpdater: NSObject, @preconcurrency SPUUserDriver {
    static let shared = AppUpdater()
    var onPresentation: ((UpdatePresentation?) -> Void)?
    private var updater: SPUUpdater?
    private var cancelDownload: (() -> Void)?
    private var pendingChoice: ((SPUUserUpdateChoice) -> Void)?
    private var active = false

    var isConfigured: Bool {
        guard let info = Bundle.main.infoDictionary,
            let feed = info["SUFeedURL"] as? String, !feed.isEmpty,
            let key = info["SUPublicEDKey"] as? String, !key.isEmpty
        else { return false }
        return true
    }

    func startIfConfigured() {
        guard isConfigured, updater == nil else { return }
        let instance = SPUUpdater(hostBundle: .main, applicationBundle: .main, userDriver: self, delegate: nil)
        do {
            try instance.start()
            updater = instance
        } catch { onPresentation?(.failed("Could not check for updates.")) }
    }

    func check() {
        startIfConfigured()
        guard let updater, updater.canCheckForUpdates else { return }
        active = true
        onPresentation?(.checking)
        updater.checkForUpdates()
    }

    func install() {
        pendingChoice?(.install)
        pendingChoice = nil
    }
    func cancel() {
        cancelDownload?()
        cancelDownload = nil
    }

    private var isWritable: Bool {
        let fm = FileManager.default
        let bundle = Bundle.main.bundleURL
        return fm.isWritableFile(atPath: bundle.path)
            && fm.isWritableFile(atPath: bundle.deletingLastPathComponent().path)
    }

    func show(_ request: SPUUpdatePermissionRequest, reply: @escaping (SUUpdatePermissionResponse) -> Void) {
        reply(SUUpdatePermissionResponse(automaticUpdateChecks: false, sendSystemProfile: false))
    }
    func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) { onPresentation?(.checking) }
    func showUpdateFound(
        with appcastItem: SUAppcastItem, state: SPUUserUpdateState, reply: @escaping (SPUUserUpdateChoice) -> Void
    ) {
        guard isWritable else {
            active = false
            onPresentation?(.failed("Could not update this copy. Open the latest release."))
            reply(.dismiss)
            return
        }
        pendingChoice = reply
        onPresentation?(.available(appcastItem.displayVersionString))
    }
    func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {}
    func showUpdateReleaseNotesFailedToDownloadWithError(_ error: Error) {}
    func showUpdateNotFoundWithError(_ error: Error, acknowledgement: @escaping () -> Void) {
        active = false
        onPresentation?(.upToDate(AppStorageIdentity.displayName))
        acknowledgement()
    }
    func showUpdaterError(_ error: Error, acknowledgement: @escaping () -> Void) {
        active = false
        onPresentation?(.failed("Could not update. Open the latest release."))
        acknowledgement()
    }
    func showDownloadInitiated(cancellation: @escaping () -> Void) {
        cancelDownload = cancellation
        onPresentation?(.downloading)
    }
    func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {}
    func showDownloadDidReceiveData(ofLength length: UInt64) {}
    func showDownloadDidStartExtractingUpdate() {
        cancelDownload = nil
        onPresentation?(.installing)
    }
    func showExtractionReceivedProgress(_ progress: Double) {}
    func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) { reply(.install) }
    func showInstallingUpdate(
        withApplicationTerminated applicationTerminated: Bool, retryTerminatingApplication: @escaping () -> Void
    ) {}
    func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) {
        acknowledgement()
        active = false
    }
    func showUpdateInFocus() {}
    func dismissUpdateInstallation() {
        pendingChoice?(.dismiss)
        pendingChoice = nil
        if active { onPresentation?(nil) }
        active = false
    }
}
