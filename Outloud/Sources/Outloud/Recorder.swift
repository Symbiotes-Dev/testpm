import AVFoundation

/// Captures the default microphone as 16 kHz mono 16-bit PCM, exactly what Scribe wants,
/// so nothing needs converting or encoding after the key is released.
final class Recorder: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate, @unchecked Sendable {
    static let sampleRate = 16_000
    /// People let go of the key while still finishing the last word.
    private static let tail: TimeInterval = 0.1
    private static let samplesPerLevel = sampleRate / 30

    /// Loudness from 0 to 1, about 30 times a second, on the main thread.
    var onLevel: (@MainActor (Float) -> Void)?

    private let control = DispatchQueue(label: "Outloud recorder control", qos: .userInteractive)
    private let samples = DispatchQueue(label: "Outloud recorder samples", qos: .userInteractive)

    // Used only on `control`.
    private var session: AVCaptureSession?
    private var deviceID: String?

    // Used only on `samples`.
    private var isCapturing = false
    private var pcm = Data()
    private var levelSum: Float = 0
    private var levelCount = 0

    /// Builds the capture session ahead of time. Doesn't turn the microphone on.
    func prepare() {
        control.async { _ = try? self.preparedSession() }
    }

    func start(onFailure: @escaping @MainActor (String) -> Void) {
        control.async {
            self.samples.sync {
                self.pcm = Data()
                self.levelSum = 0
                self.levelCount = 0
                self.isCapturing = true
            }
            do {
                let session = try self.preparedSession()
                session.startRunning()
                guard session.isRunning else {
                    self.session = nil
                    throw RecorderError.cannotStart
                }
            } catch {
                self.samples.sync { self.isCapturing = false }
                let message = error.localizedDescription
                DispatchQueue.main.async { MainActor.assumeIsolated { onFailure(message) } }
            }
        }
    }

    /// Turns the microphone off and returns what was recorded.
    func stop() async -> Data {
        await withCheckedContinuation { continuation in
            control.async {
                Thread.sleep(forTimeInterval: Self.tail)
                continuation.resume(returning: self.finish())
            }
        }
    }

    func cancel() {
        control.async { _ = self.finish() }
    }

    private func finish() -> Data {
        let recorded = samples.sync {
            isCapturing = false
            defer { pcm = Data() }
            return pcm
        }
        session?.stopRunning()
        return recorded
    }

    /// Reuses the session unless the default microphone changed (headphones plugged in, …).
    private func preparedSession() throws -> AVCaptureSession {
        guard let device = AVCaptureDevice.default(for: .audio) else { throw RecorderError.noMicrophone }
        if let session, deviceID == device.uniqueID { return session }

        let session = AVCaptureSession()
        let input = try AVCaptureDeviceInput(device: device)
        let output = AVCaptureAudioDataOutput()
        output.audioSettings = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: Self.sampleRate,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false,
        ]
        output.setSampleBufferDelegate(self, queue: samples)
        guard session.canAddInput(input), session.canAddOutput(output) else { throw RecorderError.cannotStart }
        session.addInput(input)
        session.addOutput(output)
        self.session = session
        deviceID = device.uniqueID
        return session
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard isCapturing, let data = try? buffer.dataBuffer?.dataBytes() else { return }
        pcm.append(data)
        data.withUnsafeBytes { bytes in
            for sample in bytes.bindMemory(to: Int16.self) {
                let value = Float(sample) / 32768
                levelSum += value * value
                levelCount += 1
                guard levelCount == Self.samplesPerLevel else { continue }
                let decibels = 10 * log10(max(levelSum / Float(levelCount), 1e-10))
                levelSum = 0
                levelCount = 0
                // Quiet room is around -50 dB, close speech around -15 dB.
                let level = min(max((decibels + 50) / 35, 0), 1)
                DispatchQueue.main.async { MainActor.assumeIsolated { self.onLevel?(level) } }
            }
        }
    }
}

enum RecorderError: LocalizedError {
    case noMicrophone, cannotStart

    var errorDescription: String? {
        switch self {
        case .noMicrophone: return "No microphone found"
        case .cannotStart: return "Couldn't start the microphone"
        }
    }
}
