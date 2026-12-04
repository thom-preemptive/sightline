// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import Foundation
import Sparkle

/// Sparkle auto-updates (D23). Inactive until the build carries an EdDSA public key
/// (`SIGHTLINE_SPARKLE_PUBLIC_KEY`) and a feed URL, so dev builds never phone home.
@MainActor
final class Updater {
    private let controller: SPUStandardUpdaterController?

    var isConfigured: Bool { controller != nil }

    init(bundle: Bundle = .main) {
        let key = (bundle.object(forInfoDictionaryKey: "SUPublicEDKey") as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        let feed = (bundle.object(forInfoDictionaryKey: "SUFeedURL") as? String) ?? ""
        let isTestHost = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        if key.isEmpty || feed.isEmpty || isTestHost {
            controller = nil
        } else {
            controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        }
    }

    func checkForUpdates() { controller?.checkForUpdates(nil) }
}
