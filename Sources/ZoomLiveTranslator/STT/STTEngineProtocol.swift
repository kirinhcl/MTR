import AVFoundation
import Combine

struct TranscriptionResult {
    let text: String
    let language: String
    let isFinal: Bool
    let confidence: Float
    let timestamp: TimeInterval
}

protocol STTEngine: AnyObject {
    var transcriptionPublisher: PassthroughSubject<TranscriptionResult, Never> { get }
    var isRunning: Bool { get }

    func start(locale: Locale) throws
    func stop()
    func feedAudio(_ buffer: AVAudioPCMBuffer)
}

enum STTError: LocalizedError {
    case recognizerUnavailable(String)
    case permissionDenied
    case recognitionFailed(String)
    case sessionExpired

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable(let locale):
            return "Speech recognizer not available for locale: \(locale)"
        case .permissionDenied:
            return "Speech recognition permission denied. Enable it in System Settings > Privacy & Security > Speech Recognition."
        case .recognitionFailed(let detail):
            return "Recognition failed: \(detail)"
        case .sessionExpired:
            return "Recognition session expired, restarting..."
        }
    }
}
