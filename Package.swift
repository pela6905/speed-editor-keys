// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "SpeedEditorKnappar",
    platforms: [.macOS(.v14)],
    targets: [
        // Protocol, key table, actions and profile. No AppKit, so it can be tested on its own.
        .target(name: "SpeedEditorCore"),
        // The menu bar app: device, Resolve control, UI.
        .executableTarget(name: "SpeedEditorApp", dependencies: ["SpeedEditorCore"]),
        .testTarget(name: "SpeedEditorCoreTests", dependencies: ["SpeedEditorCore"]),
    ],
    swiftLanguageModes: [.v5]
)
