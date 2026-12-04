// swift-tools-version: 6.2
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Platform-neutral core shared by the macOS app and the planned iOS app: script model,
// RSVP/PRISM chunking, playback engine, voice pacing, AI assist and telemetry.
// No AppKit or UIKit here; platform UI and input live in the app targets.
import PackageDescription

let package = Package(
    name: "SightlineCore",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [.library(name: "SightlineCore", targets: ["SightlineCore"])],
    dependencies: [.package(url: "https://github.com/aptabase/aptabase-swift.git", from: "0.4.0")],
    targets: [
        .target(name: "SightlineCore", dependencies: [.product(name: "Aptabase", package: "aptabase-swift")]),
        .testTarget(name: "SightlineCoreTests", dependencies: ["SightlineCore"]),
    ]
)
