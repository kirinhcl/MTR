import AppKit
import Combine

final class SettingsWindow {
    private var window: NSWindow?

    func show() {
        if let existing = window {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let w = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 380),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        w.title = "ZoomLive Translator Settings"
        w.center()
        w.isReleasedWhenClosed = false

        let contentView = NSView(frame: w.contentView!.bounds)
        contentView.autoresizingMask = [.width, .height]

        var yOffset: CGFloat = 340
        let state = AppState.shared

        yOffset = addSection(to: contentView, title: "Capture Mode", y: yOffset)
        let capturePopup = NSPopUpButton(frame: NSRect(x: 140, y: yOffset, width: 240, height: 25))
        CaptureMode.allCases.forEach { capturePopup.addItem(withTitle: $0.rawValue) }
        capturePopup.selectItem(withTitle: state.captureMode.rawValue)
        capturePopup.target = self
        capturePopup.action = #selector(captureModeChanged(_:))
        contentView.addSubview(capturePopup)
        yOffset -= 40

        yOffset = addSection(to: contentView, title: "Source Language", y: yOffset)
        let sourcePopup = NSPopUpButton(frame: NSRect(x: 140, y: yOffset, width: 240, height: 25))
        state.supportedSourceLocales.forEach { sourcePopup.addItem(withTitle: $0.0) }
        if let idx = state.supportedSourceLocales.firstIndex(where: { $0.1.identifier == state.sourceLocale.identifier }) {
            sourcePopup.selectItem(at: idx)
        }
        sourcePopup.target = self
        sourcePopup.action = #selector(sourceLanguageChanged(_:))
        contentView.addSubview(sourcePopup)
        yOffset -= 40

        yOffset = addSection(to: contentView, title: "Target Language", y: yOffset)
        let targetPopup = NSPopUpButton(frame: NSRect(x: 140, y: yOffset, width: 240, height: 25))
        state.supportedTargetLanguages.forEach { targetPopup.addItem(withTitle: $0.0) }
        if let idx = state.supportedTargetLanguages.firstIndex(where: { $0.1 == state.targetLanguage }) {
            targetPopup.selectItem(at: idx)
        }
        targetPopup.target = self
        targetPopup.action = #selector(targetLanguageChanged(_:))
        contentView.addSubview(targetPopup)
        yOffset -= 40

        yOffset = addSection(to: contentView, title: "Translation Engine", y: yOffset)
        let enginePopup = NSPopUpButton(frame: NSRect(x: 140, y: yOffset, width: 240, height: 25))
        TranslationEngineType.allCases.forEach { enginePopup.addItem(withTitle: $0.rawValue) }
        enginePopup.selectItem(withTitle: state.translationEngineType.rawValue)
        enginePopup.target = self
        enginePopup.action = #selector(engineChanged(_:))
        contentView.addSubview(enginePopup)
        yOffset -= 40

        yOffset = addSection(to: contentView, title: "DeepL API Key", y: yOffset)
        let deepLField = NSSecureTextField(frame: NSRect(x: 140, y: yOffset, width: 240, height: 25))
        deepLField.stringValue = state.deepLAPIKey
        deepLField.placeholderString = "Enter DeepL API key"
        deepLField.target = self
        deepLField.action = #selector(deepLKeyChanged(_:))
        contentView.addSubview(deepLField)
        yOffset -= 40

        yOffset = addSection(to: contentView, title: "OpenAI API Key", y: yOffset)
        let openAIField = NSSecureTextField(frame: NSRect(x: 140, y: yOffset, width: 240, height: 25))
        openAIField.stringValue = state.openAIAPIKey
        openAIField.placeholderString = "Enter OpenAI API key"
        openAIField.target = self
        openAIField.action = #selector(openAIKeyChanged(_:))
        contentView.addSubview(openAIField)

        w.contentView = contentView
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        window = w
    }

    private func addSection(to view: NSView, title: String, y: CGFloat) -> CGFloat {
        let label = NSTextField(frame: NSRect(x: 20, y: y, width: 110, height: 20))
        label.stringValue = title
        label.isEditable = false
        label.isBordered = false
        label.drawsBackground = false
        label.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        label.alignment = .right
        view.addSubview(label)
        return y
    }

    @objc private func captureModeChanged(_ sender: NSPopUpButton) {
        if let mode = CaptureMode(rawValue: sender.titleOfSelectedItem ?? "") {
            AppState.shared.captureMode = mode
            AppState.shared.saveSettings()
        }
    }

    @objc private func sourceLanguageChanged(_ sender: NSPopUpButton) {
        let idx = sender.indexOfSelectedItem
        let locales = AppState.shared.supportedSourceLocales
        if idx >= 0 && idx < locales.count {
            AppState.shared.sourceLocale = locales[idx].1
            AppState.shared.saveSettings()
        }
    }

    @objc private func targetLanguageChanged(_ sender: NSPopUpButton) {
        let idx = sender.indexOfSelectedItem
        let langs = AppState.shared.supportedTargetLanguages
        if idx >= 0 && idx < langs.count {
            AppState.shared.targetLanguage = langs[idx].1
            AppState.shared.saveSettings()
        }
    }

    @objc private func engineChanged(_ sender: NSPopUpButton) {
        if let engine = TranslationEngineType(rawValue: sender.titleOfSelectedItem ?? "") {
            AppState.shared.translationEngineType = engine
            AppState.shared.saveSettings()
        }
    }

    @objc private func deepLKeyChanged(_ sender: NSTextField) {
        AppState.shared.deepLAPIKey = sender.stringValue
        AppState.shared.saveSettings()
    }

    @objc private func openAIKeyChanged(_ sender: NSTextField) {
        AppState.shared.openAIAPIKey = sender.stringValue
        AppState.shared.saveSettings()
    }
}
