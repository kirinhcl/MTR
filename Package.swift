// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ZoomLiveTranslator",
    platforms: [
        .macOS(.v14)  // macOS 14+ for Core Audio Process Tap & ScreenCaptureKit audio
    ],
    targets: [
        .executableTarget(
            name: "ZoomLiveTranslator",
            path: "Sources/ZoomLiveTranslator",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Speech"),
            ]
        )
    ]
)
