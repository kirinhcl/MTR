import AppKit
import Combine

final class MenuBarController {
    private var statusItem: NSStatusItem!
    private let pipeline: TranslatorPipeline
    private let subtitleWindow: SubtitleOverlayWindow
    private let settingsWindow: SettingsWindow
    private var cancellables = Set<AnyCancellable>()

    init(pipeline: TranslatorPipeline, subtitleWindow: SubtitleOverlayWindow, settingsWindow: SettingsWindow) {
        self.pipeline = pipeline
        self.subtitleWindow = subtitleWindow
        self.settingsWindow = settingsWindow
    }

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "captions.bubble", accessibilityDescription: "ZoomLive Translator")
            button.image?.size = NSSize(width: 18, height: 18)
        }

        rebuildMenu()
        bindState()
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        let state = AppState.shared

        let statusMenuItem = NSMenuItem(title: state.statusMessage, action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)
        menu.addItem(.separator())

        if state.isTranslating {
            let stopItem = NSMenuItem(title: "Stop Translation", action: #selector(stopTranslation), keyEquivalent: "t")
            stopItem.target = self
            menu.addItem(stopItem)
        } else {
            let startItem = NSMenuItem(title: "Start Translation", action: #selector(startTranslation), keyEquivalent: "t")
            startItem.target = self
            menu.addItem(startItem)
        }

        menu.addItem(.separator())

        let subtitleItem = NSMenuItem(
            title: "Show Subtitles",
            action: #selector(toggleSubtitles),
            keyEquivalent: "s"
        )
        subtitleItem.target = self
        subtitleItem.state = state.showSubtitleWindow ? .on : .off
        menu.addItem(subtitleItem)

        menu.addItem(.separator())

        let modeMenu = NSMenu()
        CaptureMode.allCases.forEach { mode in
            let item = NSMenuItem(title: mode.rawValue, action: #selector(setCaptureMode(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = mode
            item.state = state.captureMode == mode ? .on : .off
            modeMenu.addItem(item)
        }
        let modeItem = NSMenuItem(title: "Capture Mode", action: nil, keyEquivalent: "")
        modeItem.submenu = modeMenu
        menu.addItem(modeItem)

        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func bindState() {
        let state = AppState.shared

        state.$isTranslating
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.rebuildMenu() }
            .store(in: &cancellables)

        state.$statusMessage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.rebuildMenu() }
            .store(in: &cancellables)

        state.$showSubtitleWindow
            .receive(on: DispatchQueue.main)
            .sink { [weak self] show in
                if show {
                    self?.subtitleWindow.show()
                } else {
                    self?.subtitleWindow.hide()
                }
            }
            .store(in: &cancellables)
    }

    @objc private func startTranslation() {
        Task {
            do {
                try await pipeline.start()
                if AppState.shared.showSubtitleWindow {
                    await MainActor.run { subtitleWindow.show() }
                }
            } catch {
                await MainActor.run {
                    AppState.shared.statusMessage = "Error: \(error.localizedDescription)"
                    showAlert(title: "Failed to Start", message: error.localizedDescription)
                }
            }
        }
    }

    @objc private func stopTranslation() {
        pipeline.stop()
    }

    @objc private func toggleSubtitles() {
        AppState.shared.showSubtitleWindow.toggle()
    }

    @objc private func setCaptureMode(_ sender: NSMenuItem) {
        guard let mode = sender.representedObject as? CaptureMode else { return }
        AppState.shared.captureMode = mode
        AppState.shared.saveSettings()
        rebuildMenu()
    }

    @objc private func openSettings() {
        settingsWindow.show()
    }

    @objc private func quit() {
        pipeline.stop()
        subtitleWindow.hide()
        NSApp.terminate(nil)
    }

    private func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
