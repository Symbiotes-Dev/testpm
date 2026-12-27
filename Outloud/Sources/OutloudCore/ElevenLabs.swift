import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// ElevenLabs batch speech-to-text: POST /v1/speech-to-text (multipart/form-data).
public enum ElevenLabs {
    static let service = "ElevenLabs"
    public static let host = URL(string: "https://api.elevenlabs.io")!

    /// `pcm` must be 16 kHz, mono, 16-bit little-endian samples with no header.
    static func request(pcm: Data, apiKey: String, boundary: String = "outloud-\(UUID().uuidString)") -> URLRequest {
        let fields = [
            ("model_id", "scribe_v2"),
            // Headerless PCM skips server-side decoding; ElevenLabs documents it as lower latency.
            ("file_format", "pcm_s16le_16"),
            ("timestamps_granularity", "none"),
            ("diarize", "false"),
            // Otherwise "(laughter)" and the like would be typed into the user's document.
            ("tag_audio_events", "false"),
            // Keep the "um"s: the raw version has to be raw. Gemini does the cleaning.
            ("no_verbatim", "false"),
        ]
        var body = Data(capacity: pcm.count + 1024)
        for (name, value) in fields {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"audio.pcm\"\r\nContent-Type: application/octet-stream\r\n\r\n".utf8))
        body.append(pcm)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))

        var request = URLRequest(url: host.appendingPathComponent("v1/speech-to-text"))
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue(apiKey, forHTTPHeaderField: "xi-api-key")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        return request
    }

    static func parse(_ data: Data, status: Int) throws -> String {
        guard (200..<300).contains(status) else {
            // 401 also covers keys that lack a permission, so only blame the key itself when told to.
            if status == 401, String(decoding: data, as: UTF8.self).contains("invalid_api_key") {
                throw ServiceError.badKey(service: service)
            }
            throw ServiceError.http(service: service, status: status, message: errorMessage(data))
        }
        struct Response: Decodable { let text: String }
        guard let response = try? JSONDecoder().decode(Response.self, from: data) else {
            throw ServiceError.badResponse(service: service, message: "unexpected response")
        }
        return response.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Errors arrive as {"detail": {"message": …}}, {"detail": "…"} or {"detail": [{"msg": …}]}.
    private static func errorMessage(_ data: Data) -> String {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return "" }
        if let detail = json["detail"] as? [String: Any] { return detail["message"] as? String ?? "" }
        if let detail = json["detail"] as? [[String: Any]] { return detail.first?["msg"] as? String ?? "" }
        return json["detail"] as? String ?? ""
    }
}
