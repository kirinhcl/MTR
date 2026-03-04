import ScreenCaptureKit
import AVFoundation
import Combine

final class ScreenCaptureAudioEngine: NSObject, AudioCaptureEngine {
    let audioPublisher = PassthroughSubject<AudioChunk, Never>()
    private(set) var isCapturing = false

    private var stream: SCStream?
    private let outputQueue = DispatchQueue(label: "com.zoomlivetranslator.screencapture.audio")

    private let sampleRate: Double
    private let channelCount: Int

    init(sampleRate: Double = 16000, channelCount: Int = 1) {
        self.sampleRate = sampleRate
        self.channelCount = channelCount
        super.init()
    }

    func startCapture() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let display = content.displays.first else {
            throw AudioCaptureError.noDisplayFound
        }

        let config = SCStreamConfiguration()
        config.capturesAudio = true
        config.excludesCurrentProcessAudio = true
        config.sampleRate = Int(sampleRate)
        config.channelCount = channelCount
        config.minimumFrameInterval = CMTime(value: 1, timescale: 1)

        let filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])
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

extension ScreenCaptureAudioEngine: SCStreamDelegate {
    func stream(_ stream: SCStream, didStopWithError error: Error) {
        isCapturing = false
    }
}

extension ScreenCaptureAudioEngine: SCStreamOutput {
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio else { return }
        guard let pcmBuffer = SampleBufferConverter.toPCMBuffer(sampleBuffer) else { return }

        let chunk = AudioChunk(
            buffer: pcmBuffer,
            timestamp: CACurrentMediaTime()
        )
        audioPublisher.send(chunk)
    }
}

enum SampleBufferConverter {
    static func toPCMBuffer(_ sampleBuffer: CMSampleBuffer) -> AVAudioPCMBuffer? {
        guard let formatDesc = sampleBuffer.formatDescription else { return nil }
        guard let asbdPtr = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc) else { return nil }
        guard let avFormat = AVAudioFormat(streamDescription: asbdPtr) else { return nil }

        let frameCount = CMSampleBufferGetNumSamples(sampleBuffer)
        guard let pcmBuffer = AVAudioPCMBuffer(pcmFormat: avFormat, frameCapacity: AVAudioFrameCount(frameCount)) else {
            return nil
        }
        pcmBuffer.frameLength = AVAudioFrameCount(frameCount)

        guard let blockBuffer = CMSampleBufferGetDataBuffer(sampleBuffer) else { return nil }
        var totalLength: Int = 0
        var dataPointer: UnsafeMutablePointer<Int8>?
        let status = CMBlockBufferGetDataPointer(blockBuffer, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: &totalLength, dataPointerOut: &dataPointer)
        guard status == noErr, let data = dataPointer else { return nil }

        if let channelData = pcmBuffer.floatChannelData {
            let byteCount = min(totalLength, Int(pcmBuffer.frameCapacity) * MemoryLayout<Float>.size)
            memcpy(channelData[0], data, byteCount)
        } else if let channelData = pcmBuffer.int16ChannelData {
            let byteCount = min(totalLength, Int(pcmBuffer.frameCapacity) * MemoryLayout<Int16>.size)
            memcpy(channelData[0], data, byteCount)
        }

        return pcmBuffer
    }
}
