import ScreenCaptureKit
import AVFoundation
import Combine

final class AppSpecificAudioEngine: NSObject, AudioCaptureEngine {
    let audioPublisher = PassthroughSubject<AudioChunk, Never>()
    private(set) var isCapturing = false

    private var stream: SCStream?
    private let outputQueue = DispatchQueue(label: "com.zoomlivetranslator.appaudio")
    private let targetBundleID: String

    init(targetBundleID: String = "us.zoom.xos") {
        self.targetBundleID = targetBundleID
        super.init()
    }

    func startCapture() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let display = content.displays.first else {
            throw AudioCaptureError.noDisplayFound
        }

        let zoomApps = content.applications.filter { $0.bundleIdentifier == targetBundleID }
        guard !zoomApps.isEmpty else {
            throw AudioCaptureError.processNotFound("Zoom (\(targetBundleID))")
        }

        let nonZoomApps = content.applications.filter { $0.bundleIdentifier != targetBundleID }

        let config = SCStreamConfiguration()
        config.capturesAudio = true
        config.excludesCurrentProcessAudio = true
        config.sampleRate = 16000
        config.channelCount = 1
        config.minimumFrameInterval = CMTime(value: 1, timescale: 1)

        let filter = SCContentFilter(
            display: display,
            excludingApplications: nonZoomApps,
            exceptingWindows: []
        )

        let newStream = SCStream(filter: filter, configuration: config, delegate: self)
        try newStream.addStreamOutput(self, type: .audio, sampleHandlerQueue: outputQueue)
        try await newStream.startCapture()

        stream = newStream
        isCapturing = true
    }

    func stopCapture() {
        guard isCapturing else { return }
        isCapturing = false
        Task {
            try? await stream?.stopCapture()
            stream = nil
        }
    }
}

extension AppSpecificAudioEngine: SCStreamDelegate {
    func stream(_ stream: SCStream, didStopWithError error: Error) {
        isCapturing = false
    }
}

extension AppSpecificAudioEngine: SCStreamOutput {
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio else { return }
        guard let pcmBuffer = SampleBufferConverter.toPCMBuffer(sampleBuffer) else { return }

        let chunk = AudioChunk(buffer: pcmBuffer, timestamp: CACurrentMediaTime())
        audioPublisher.send(chunk)
    }
}
