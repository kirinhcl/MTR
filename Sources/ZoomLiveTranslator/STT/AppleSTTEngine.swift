import Speech
import AVFoundation
import Combine

final class AppleSTTEngine: STTEngine {
    let transcriptionPublisher = PassthroughSubject<TranscriptionResult, Never>()
    private(set) var isRunning = false

    private var recognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var restartTimer: Timer?

    private let maxSessionDuration: TimeInterval = 55
    private var sessionStartTime: Date?
    private var currentLocale: Locale = Locale(identifier: "zh-CN")

    func start(locale: Locale) throws {
        currentLocale = locale

        guard let rec = SFSpeechRecognizer(locale: locale) else {
            throw STTError.recognizerUnavailable(locale.identifier)
        }
        guard rec.isAvailable else {
            throw STTError.recognizerUnavailable(locale.identifier)
        }
        recognizer = rec

        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                switch status {
                case .authorized:
                    try? self?.startRecognitionSession()
                case .denied, .restricted:
                    self?.transcriptionPublisher.send(TranscriptionResult(
                        text: "[Speech recognition permission denied]",
                        language: locale.identifier,
                        isFinal: true,
                        confidence: 0,
                        timestamp: CACurrentMediaTime()
                    ))
                default:
                    break
                }
            }
        }
    }

    func stop() {
        isRunning = false
        restartTimer?.invalidate()
        restartTimer = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil
    }

    func feedAudio(_ buffer: AVAudioPCMBuffer) {
        recognitionRequest?.append(buffer)
    }

    private func startRecognitionSession() throws {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = false
        if #available(macOS 14, *) {
            request.addsPunctuation = true
        }

        recognitionRequest = request
        sessionStartTime = Date()
        isRunning = true

        recognitionTask = recognizer?.recognitionTask(with: request) { [weak self] result, error in
            guard let self = self else { return }

            if let result = result {
                let transcription = TranscriptionResult(
                    text: result.bestTranscription.formattedString,
                    language: self.currentLocale.language.languageCode?.identifier ?? "unknown",
                    isFinal: result.isFinal,
                    confidence: result.bestTranscription.segments.last?.confidence ?? 0,
                    timestamp: CACurrentMediaTime()
                )
                self.transcriptionPublisher.send(transcription)
            }

            if error != nil || (result?.isFinal == true) {
                self.scheduleRestart()
            }
        }

        scheduleSessionTimeout()
    }

    private func scheduleSessionTimeout() {
        restartTimer?.invalidate()
        restartTimer = Timer.scheduledTimer(withTimeInterval: maxSessionDuration, repeats: false) { [weak self] _ in
            self?.restartSession()
        }
    }

    private func scheduleRestart() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.restartSession()
        }
    }

    private func restartSession() {
        guard isRunning else { return }
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil

        try? startRecognitionSession()
    }
}
