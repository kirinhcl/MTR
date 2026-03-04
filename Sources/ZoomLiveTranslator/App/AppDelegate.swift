import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBarController: MenuBarController!
    private let pipeline = TranslatorPipeline()
    private let subtitleWindow = SubtitleOverlayWindow()
    private let settingsWindow = SettingsWindow()

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuBarController = MenuBarController(
            pipeline: pipeline,
            subtitleWindow: subtitleWindow,
            settingsWindow: settingsWindow
        )
        menuBarController.setup()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}
