import AppKit
import OSLog
import OutloudCore

/// Key down → record → transcribe → clean → paste.
@MainActor
final class DictationController {
    private let settings: AppSettings
    private let history: HistoryStore
    private let permissions: Permissions
    private let indicator: Indicator
    private let recorder = Recorder()
    private let engine = DictationEngine()
    private let paster = Paster()
    private let log = Logger(subsystem: "com.outloud.app", category: "dictation")

    /// Asks the app to open a window, because dictation can't work until the user does something there.
    var onNeedsSetup: (() -> Void)?
    var onNeedsKey: (() -> Void)?

    private(set) var isRecording = false { didSet { onRecordingChange?(isRecording) } }
    var onRecordingChange: ((Bool) -> Void)?

    /// Audio whose transcription failed, kept in memory so the user needn't say it again.
    private(set) var failedAudio: Data?

    /// The newest job. Each job waits for the one before it, so text always lands in spoken order.
    private var lastJob: Task<Void, Never>?
    private var pendingJobs = 0

    init(settings: AppSettings, history: HistoryStore, permissions: Permissions, indicator: Indicator) {
        self.settings = settings
        self.history = history
        self.permissions = permissions
        self.indicator = indicator
        recorder.onLevel = { indicator.add(level: $0) }
    }

    func prepareMicrophone() { if permissions.microphone { recorder.prepare() } }

    func handle(_ action: HoldToTalk.Action) {
        switch action {
        case .start: start()
        case .stop: stop()
        case .cancel: cancel()
        }
    }

    private func start() {
        guard permissions.microphone else { onNeedsSetup?(); return }
        guard !settings.elevenLabsKey.isEmpty else { onNeedsKey?(); return }
        isRecording = true
        indicator.show(.listening)
        recorder.start { [weak self] message in
            guard let self, self.isRecording else { return }
            self.isRecording = false
            self.indicator.show(.message(message))
        }
        engine.prewarm(cleanup: settings.cleanupEnabled && !settings.geminiKey.isEmpty)
    }

    private func cancel() {
        guard isRecording else { return }
        isRecording = false
        recorder.cancel()
        indicator.show(pendingJobs > 0 ? .working : .hidden)
    }

    private func stop() {
        guard isRecording else { return }
        isRecording = false
        indicator.show(.working)
        enqueue { [recorder] in await recorder.stop() }
    }

    func retryFailed() {
        guard let audio = failedAudio else { return }
        failedAudio = nil
        indicator.show(.working)
        enqueue { audio }
    }

    private func enqueue(_ audio: @escaping () async -> Data) {
        let previous = lastJob
        let config = settings.dictationConfig
        pendingJobs += 1
        lastJob = Task {
            let problem = await run(audio, config: config, after: previous)
            pendingJobs -= 1
            // A newer recording owns the indicator while it runs.
            guard !isRecording else { return }
            if let problem {
                indicator.show(.message(problem))
            } else if pendingJobs == 0 {
                indicator.show(.hidden)
            }
        }
    }

    /// Returns a message for the user if something went wrong.
    private func run(_ audio: () async -> Data, config: DictationConfig, after previous: Task<Void, Never>?) async -> String? {
        let pcm = await audio()
        let released = ContinuousClock.now
        // A working microphone always has some noise; pure zeros mean it is muted or blocked.
        guard pcm.contains(where: { $0 != 0 }) else {
            await previous?.value
            return "No sound from the microphone"
        }
        let result: DictationResult
        do {
            result = try await engine.process(pcm: pcm, config: config)
        } catch {
            await previous?.value
            failedAudio = pcm
            return "\(error.localizedDescription). Use Retry in the Outloud menu."
        }
        await previous?.value
        guard !result.raw.isEmpty else { return "Didn't catch any words" }

        // Saved before pasting, so the text is safe even if the paste goes nowhere.
        let entry = HistoryEntry(result: result, app: NSWorkspace.shared.frontmostApplication?.localizedName)
        history.add(entry)
        paster.paste(entry.pasted)
        log.info("Pasted after \(String(describing: ContinuousClock.now - released), privacy: .public)")
        return result.cleanupProblem.map { "Pasted without cleanup. \($0)" }
    }
}
