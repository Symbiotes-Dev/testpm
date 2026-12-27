import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct DictationConfig: Sendable {
    public var elevenLabsKey: String
    public var geminiKey: String
    public var cleanupEnabled: Bool
    public var instructions: String
    public var model: GeminiModel

    public init(elevenLabsKey: String, geminiKey: String, cleanupEnabled: Bool, instructions: String, model: GeminiModel) {
        self.elevenLabsKey = elevenLabsKey
        self.geminiKey = geminiKey
        self.cleanupEnabled = cleanupEnabled
        self.instructions = instructions
        self.model = model
    }
}

public struct DictationResult: Sendable, Equatable {
    public var raw: String
    /// nil when cleanup was off, skipped or failed; the raw text is pasted then.
    public var cleaned: String?
    /// Why there is no cleaned version, if cleanup was wanted.
    public var cleanupProblem: String?
}

/// Audio in, text out.
public final class DictationEngine: Sendable {
    private let session: URLSession

    public init(configuration: URLSessionConfiguration = .ephemeral) {
        // Ephemeral: no transcripts or audio end up in an on-disk URL cache.
        session = URLSession(configuration: configuration)
    }

    /// Opens the TLS connections while the user is still talking, so the real requests
    /// don't pay for the handshakes. Sends no key and no user data.
    public func prewarm(cleanup: Bool) {
        for host in cleanup ? [ElevenLabs.host, Gemini.host] : [ElevenLabs.host] {
            var request = URLRequest(url: host)
            request.httpMethod = "HEAD"
            request.timeoutInterval = 10
            session.dataTask(with: request).resume()
        }
    }

    /// Throws only if transcription fails. A failed cleanup falls back to the raw text.
    public func process(pcm: Data, config: DictationConfig) async throws -> DictationResult {
        let (data, status) = try await send(
            ElevenLabs.request(pcm: pcm, apiKey: config.elevenLabsKey), service: ElevenLabs.service, session: session)
        let raw = try ElevenLabs.parse(data, status: status)

        guard !raw.isEmpty, config.cleanupEnabled else { return DictationResult(raw: raw) }
        guard !config.geminiKey.isEmpty else {
            return DictationResult(raw: raw, cleanupProblem: "No Gemini API key")
        }
        do {
            return DictationResult(raw: raw, cleaned: try await clean(raw, config: config))
        } catch {
            return DictationResult(raw: raw, cleanupProblem: error.localizedDescription)
        }
    }

    private func clean(_ raw: String, config: DictationConfig) async throws -> String {
        let request = try Gemini.request(
            text: raw, instructions: config.instructions, model: config.model, apiKey: config.geminiKey)
        let (data, status) = try await send(request, service: Gemini.service, session: session)
        let cleaned = try Gemini.parse(data, status: status)
        // Cleanup never makes text much longer. If it did, the model answered the dictation
        // instead of cleaning it. Custom instructions may legitimately expand, so leave those be.
        if config.instructions == defaultCleanupInstructions, cleaned.count > raw.count * 3 / 2 + 40 {
            throw ServiceError.badResponse(service: Gemini.service, message: "rewrote the text instead of cleaning it")
        }
        return cleaned
    }
}
