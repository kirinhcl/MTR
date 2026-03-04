import Foundation
import Combine

enum CaptureMode: String, CaseIterable {
    case systemAudio = "System Audio"
    case zoomOnly = "Zoom Only"
}

enum TranslationEngineType: String, CaseIterable {
    case deepL = "DeepL"
    case gpt = "GPT"
    case none = "None"
}

final class AppState: ObservableObject {
    static let shared = AppState()

    @Published var isTranslating = false
    @Published var captureMode: CaptureMode = .systemAudio
    @Published var sourceLocale: Locale = Locale(identifier: "zh-CN")
    @Published var targetLanguage: String = "en"
    @Published var translationEngineType: TranslationEngineType = .deepL
    @Published var deepLAPIKey: String = ""
    @Published var openAIAPIKey: String = ""

    @Published var currentOriginalText: String = ""
    @Published var currentTranslatedText: String = ""
    @Published var statusMessage: String = "Ready"

    @Published var showSubtitleWindow: Bool = true

    var supportedSourceLocales: [(String, Locale)] {
        [
            ("Chinese (Mandarin)", Locale(identifier: "zh-CN")),
            ("English (US)", Locale(identifier: "en-US")),
            ("Japanese", Locale(identifier: "ja-JP")),
            ("Korean", Locale(identifier: "ko-KR")),
            ("French", Locale(identifier: "fr-FR")),
            ("German", Locale(identifier: "de-DE")),
            ("Spanish", Locale(identifier: "es-ES")),
            ("Russian", Locale(identifier: "ru-RU")),
        ]
    }

    var supportedTargetLanguages: [(String, String)] {
        [
            ("English", "en"),
            ("Chinese", "zh"),
            ("Japanese", "ja"),
            ("Korean", "ko"),
            ("French", "fr"),
            ("German", "de"),
            ("Spanish", "es"),
            ("Russian", "ru"),
        ]
    }

    private init() {
        loadSettings()
    }

    func saveSettings() {
        let defaults = UserDefaults.standard
        defaults.set(captureMode.rawValue, forKey: "captureMode")
        defaults.set(sourceLocale.identifier, forKey: "sourceLocale")
        defaults.set(targetLanguage, forKey: "targetLanguage")
        defaults.set(translationEngineType.rawValue, forKey: "translationEngine")
        defaults.set(deepLAPIKey, forKey: "deepLAPIKey")
        defaults.set(openAIAPIKey, forKey: "openAIAPIKey")
    }

    private func loadSettings() {
        let defaults = UserDefaults.standard
        if let mode = defaults.string(forKey: "captureMode"),
           let cm = CaptureMode(rawValue: mode) {
            captureMode = cm
        }
        if let localeID = defaults.string(forKey: "sourceLocale") {
            sourceLocale = Locale(identifier: localeID)
        }
        if let target = defaults.string(forKey: "targetLanguage") {
            targetLanguage = target
        }
        if let engine = defaults.string(forKey: "translationEngine"),
           let et = TranslationEngineType(rawValue: engine) {
            translationEngineType = et
        }
        deepLAPIKey = defaults.string(forKey: "deepLAPIKey") ?? ""
        openAIAPIKey = defaults.string(forKey: "openAIAPIKey") ?? ""
    }
}
