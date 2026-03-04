import AVFoundation
import Combine

struct AudioChunk {
    let buffer: AVAudioPCMBuffer
    let timestamp: TimeInterval
}

protocol AudioCaptureEngine: AnyObject {
    var audioPublisher: PassthroughSubject<AudioChunk, Never> { get }
    var isCapturing: Bool { get }
    func startCapture() async throws
    func stopCapture()
}

enum AudioCaptureError: LocalizedError {
    case permissionDenied
    case noDisplayFound
    case captureStartFailed(String)
    case processNotFound(String)
    case unsupportedOS

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Screen recording permission is required. Please enable it in System Settings > Privacy & Security > Screen Recording."
        case .noDisplayFound:
            return "No display found for audio capture."
        case .captureStartFailed(let detail):
            return "Failed to start audio capture: \(detail)"
        case .processNotFound(let name):
            return "Process '\(name)' not found."
        case .unsupportedOS:
            return "This feature requires macOS 14.2 or later."
        }
    }
}
