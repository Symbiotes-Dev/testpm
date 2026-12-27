import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum GeminiModel: String, CaseIterable, Identifiable, Sendable {
    case flash36 = "gemini-3.6-flash"
    case flash38 = "gemini-3.8-flash"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .flash36: return "Gemini 3.6 Flash (fastest)"
        case .flash38: return "Gemini 3.8 Flash (newest)"
        }
    }

    /// The lowest level each model accepts. 3.8 Flash returns an error for MINIMAL.
    var thinkingLevel: String {
        switch self {
        case .flash36: return "MINIMAL"
        case .flash38: return "LOW"
        }
    }
}

/// Gemini API: POST /v1beta/models/{model}:generateContent
public enum Gemini {
    static let service = "Gemini"
    public static let host = URL(string: "https://generativelanguage.googleapis.com")!

    private struct Part: Codable { var text: String?; var thought: Bool? }
    private struct Content: Codable { var role: String?; var parts: [Part]? }

    private struct Request: Encodable {
        struct Config: Encodable {
            struct Thinking: Encodable { let thinkingLevel: String }
            let thinkingConfig: Thinking
        }
        let systemInstruction: Content
        let contents: [Content]
        let generationConfig: Config
    }

    private struct Response: Decodable {
        struct Candidate: Decodable { let content: Content?; let finishReason: String? }
        let candidates: [Candidate]?
    }

    static func request(text: String, instructions: String, model: GeminiModel, apiKey: String) throws -> URLRequest {
        var request = URLRequest(url: URL(string: "\(host.absoluteString)/v1beta/models/\(model.rawValue):generateContent")!)
        request.httpMethod = "POST"
        // Give up fairly soon: the raw text is ready to paste. Long dictations get longer.
        request.timeoutInterval = 10 + Double(text.count) / 400
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(Request(
            systemInstruction: Content(parts: [Part(text: instructions)]),
            contents: [Content(role: "user", parts: [Part(text: text)])],
            generationConfig: .init(thinkingConfig: .init(thinkingLevel: model.thinkingLevel))
        ))
        return request
    }

    static func parse(_ data: Data, status: Int) throws -> String {
        guard (200..<300).contains(status) else {
            let error = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["error"] as? [String: Any]
            let message = error?["message"] as? String ?? ""
            // A wrong key comes back as 400 INVALID_ARGUMENT, not 401.
            if status == 401 || status == 403 || message.contains("API key") { throw ServiceError.badKey(service: service) }
            throw ServiceError.http(service: service, status: status, message: message)
        }
        guard let candidate = (try? JSONDecoder().decode(Response.self, from: data))?.candidates?.first else {
            throw ServiceError.badResponse(service: service, message: "no answer (possibly blocked)")
        }
        // Anything but STOP (MAX_TOKENS, SAFETY, …) means the text is cut short or missing.
        guard candidate.finishReason == "STOP" else {
            throw ServiceError.badResponse(service: service, message: "stopped early (\(candidate.finishReason ?? "unknown"))")
        }
        let text = (candidate.content?.parts ?? [])
            .filter { $0.thought != true }
            .compactMap(\.text)
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ServiceError.badResponse(service: service, message: "empty answer") }
        return text
    }
}
