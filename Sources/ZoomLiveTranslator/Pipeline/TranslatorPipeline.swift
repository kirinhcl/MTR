import Foundation
import Combine
import AVFoundation

final class TranslatorPipeline {
    private let state: AppState
    private var audioEngine: AudioCaptureEngine?
    private var sttEngine: STTEngine?
    private var translationEngine: TranslationEngine?

    private var cancellables = Set<AnyCancellable>()
    private let translationQueue = DispatchQueue(label: "com.zoomlivetranslator.translation")

    init(state: AppState = .shared) {
        self.state = state
    }

    func start() async throws {
        stop()

        let capture = createAudioEngine()
        audioEngine = capture

        let stt = AppleSTTEngine()
        sttEngine = stt

        translationEngine = createTranslationEngine()

        capture.audioPublisher
            .receive(on: DispatchQueue.global(qos: .userInteractive))
            .sink { [weak stt] chunk in
                stt?.feedAudio(chunk.buffer)
            }
            .store(in: &cancellables)

        stt.transcriptionPublisher
            .sink { [weak self] result in
                self?.handleTranscription(result)
            }
            .store(in: &cancellables)

        try stt.start(locale: state.sourceLocale)
        try await capture.startCapture()

        DispatchQueue.main.async {
            self.state.isTranslating = true
            self.state.statusMessage = "Translating..."
        }
    }

    func stop() {
        cancellables.removeAll()
        audioEngine?.stopCapture()
        sttEngine?.stop()
        audioEngine = nil
        sttEngine = nil
        translationEngine = nil

        DispatchQueue.main.async {
            self.state.isTranslating = false
            self.state.statusMessage = "Stopped"
        }
    }

    private func createAudioEngine() -> AudioCaptureEngine {
        switch state.captureMode {
        case .zoomOnly:
            return AppSpecificAudioEngine(targetBundleID: "us.zoom.xos")
        case .systemAudio:
            return ScreenCaptureAudioEngine()
        }
    }

    private func createTranslationEngine() -> TranslationEngine? {
        switch state.translationEngineType {
        case .deepL:
            return DeepLTranslationEngine(apiKey: state.deepLAPIKey)
        case .gpt:
            return GPTTranslationEngine(apiKey: state.openAIAPIKey)
        case .none:
            return nil
        }
    }

    private func handleTranscription(_ result: TranscriptionResult) {
        DispatchQueue.main.async {
            self.state.currentOriginalText = result.text
        }

        guard result.isFinal, !result.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

        guard let engine = translationEngine else {
            DispatchQueue.main.async {
                self.state.currentTranslatedText = result.text
            }
            return
        }

        let sourceLanguage = result.language
        let targetLanguage = state.targetLanguage

        if sourceLanguage.hasPrefix(targetLanguage) || targetLanguage.hasPrefix(sourceLanguage) {
            DispatchQueue.main.async {
                self.state.currentTranslatedText = result.text
            }
            return
        }

        let request = TranslationRequest(
            text: result.text,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )

        Task {
            do {
                let response = try await engine.translate(request)
                await MainActor.run {
                    self.state.currentTranslatedText = response.translatedText
                }
            } catch {
                await MainActor.run {
                    self.state.currentTranslatedText = "[Translation error: \(error.localizedDescription)]"
                }
            }
        }
    }
}
