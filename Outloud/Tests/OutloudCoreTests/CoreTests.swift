import XCTest
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import OutloudCore

/// Answers requests by host, so the whole pipeline runs without a network.
final class StubProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: (URLRequest) throws -> (Int, String) = { _ in (500, "") }
    nonisolated(unsafe) static var hosts: [String] = []

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        Self.hosts.append(request.url!.host!)
        do {
            let (status, body) = try Self.handler(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
}

final class CoreTests: XCTestCase {
    let speech = "api.elevenlabs.io", gemini = "generativelanguage.googleapis.com"
    let rawJSON = #"{"language_code":"eng","language_probability":0.99,"text":" Um, send it Tuesday, no, Wednesday. ","words":[]}"#
    let raw = "Um, send it Tuesday, no, Wednesday."

    func geminiJSON(_ text: String, finish: String = "STOP") -> String {
        #"{"candidates":[{"content":{"role":"model","parts":[{"text":"thinking","thought":true},{"text":"\#(text)"}]},"finishReason":"\#(finish)"}]}"#
    }

    func run(cleanup: Bool = true, geminiKey: String = "g", instructions: String = defaultCleanupInstructions,
             speechReply: @escaping () throws -> (Int, String), geminiReply: @escaping () throws -> (Int, String) = { (500, "") }) async throws -> DictationResult {
        StubProtocol.hosts = []
        StubProtocol.handler = { $0.url!.host == "api.elevenlabs.io" ? try speechReply() : try geminiReply() }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubProtocol.self]
        return try await DictationEngine(configuration: configuration).process(pcm: Data(count: 3200), config: DictationConfig(
            elevenLabsKey: "e", geminiKey: geminiKey, cleanupEnabled: cleanup, instructions: instructions, model: .flash36))
    }

    // MARK: Pipeline

    func testCleansText() async throws {
        let result = try await run(speechReply: { (200, self.rawJSON) }, geminiReply: { (200, self.geminiJSON("Send it Wednesday.")) })
        XCTAssertEqual(result, DictationResult(raw: raw, cleaned: "Send it Wednesday."))
        XCTAssertEqual(StubProtocol.hosts, [speech, gemini])
    }

    func testCleanupOffNeverCallsGemini() async throws {
        let result = try await run(cleanup: false, speechReply: { (200, self.rawJSON) })
        XCTAssertEqual(result, DictationResult(raw: raw))
        XCTAssertEqual(StubProtocol.hosts, [speech])
    }

    func testMissingGeminiKeyFallsBackToRaw() async throws {
        let result = try await run(geminiKey: "", speechReply: { (200, self.rawJSON) })
        XCTAssertEqual(result, DictationResult(raw: raw, cleanupProblem: "No Gemini API key"))
        XCTAssertEqual(StubProtocol.hosts, [speech])
    }

    func testEveryCleanupFailureFallsBackToRaw() async throws {
        let badKey = #"{"error":{"code":400,"message":"API key not valid. Please pass a valid API key.","status":"INVALID_ARGUMENT"}}"#
        let failures: [(String, () throws -> (Int, String))] = [
            ("server error", { (503, "") }),
            ("bad key", { (400, badKey) }),
            ("rate limit", { (429, "{}") }),
            ("garbage", { (200, "<html>") }),
            ("blocked", { (200, #"{"promptFeedback":{"blockReason":"SAFETY"}}"#) }),
            ("cut off", { (200, self.geminiJSON("Send", finish: "MAX_TOKENS")) }),
            ("empty", { (200, self.geminiJSON("")) }),
            ("timeout", { throw URLError(.timedOut) }),
            ("answered instead of cleaning", { (200, self.geminiJSON(String(repeating: "essay ", count: 100))) }),
        ]
        for (name, reply) in failures {
            let result = try await run(speechReply: { (200, self.rawJSON) }, geminiReply: reply)
            XCTAssertEqual(result.raw, raw, name)
            XCTAssertNil(result.cleaned, name)
            XCTAssertNotNil(result.cleanupProblem, name)
        }
    }

    func testCustomInstructionsMayExpand() async throws {
        let long = String(repeating: "word ", count: 100) + "end"
        let result = try await run(instructions: "Expand this.", speechReply: { (200, self.rawJSON) }, geminiReply: { (200, self.geminiJSON(long)) })
        XCTAssertEqual(result.cleaned, long)
    }

    func testSpeechServerErrorIsRetriedOnce() async throws {
        var calls = 0
        let result = try await run(cleanup: false, speechReply: { calls += 1; return calls == 1 ? (502, "") : (200, self.rawJSON) })
        XCTAssertEqual(result.raw, raw)
        XCTAssertEqual(calls, 2)
    }

    func testSpeechErrorsAreReported() async {
        for (status, body, expected) in [
            (401, #"{"detail":{"status":"invalid_api_key","message":"Invalid API key"}}"#, ServiceError.badKey(service: "ElevenLabs")),
            (401, #"{"detail":{"status":"missing_permissions","message":"Needs speech_to_text"}}"#, .http(service: "ElevenLabs", status: 401, message: "Needs speech_to_text")),
            (400, #"{"detail":{"status":"x","message":"Too short"}}"#, .http(service: "ElevenLabs", status: 400, message: "Too short")),
            (422, #"{"detail":[{"msg":"field required"}]}"#, .http(service: "ElevenLabs", status: 422, message: "field required")),
        ] {
            do {
                _ = try await run(speechReply: { (status, body) })
                XCTFail("expected an error for \(status)")
            } catch { XCTAssertEqual(error as? ServiceError, expected) }
        }
    }

    // MARK: Requests

    func testSpeechRequest() throws {
        let pcm = Data([0, 1, 13, 10, 255])
        let request = ElevenLabs.request(pcm: pcm, apiKey: "secret", boundary: "B")
        XCTAssertEqual(request.url?.absoluteString, "https://api.elevenlabs.io/v1/speech-to-text")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "xi-api-key"), "secret")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "multipart/form-data; boundary=B")
        let body = try XCTUnwrap(request.httpBody)
        XCTAssertNotNil(body.range(of: Data("--B\r\nContent-Disposition: form-data; name=\"model_id\"\r\n\r\nscribe_v2\r\n".utf8)))
        XCTAssertNotNil(body.range(of: Data("name=\"file_format\"\r\n\r\npcm_s16le_16\r\n".utf8)))
        XCTAssertNotNil(body.range(of: Data("application/octet-stream\r\n\r\n".utf8) + pcm + Data("\r\n--B--\r\n".utf8)))
    }

    func testGeminiRequest() throws {
        for (model, level) in [(GeminiModel.flash36, "MINIMAL"), (.flash38, "LOW")] {
            let request = try Gemini.request(text: "hi \"there\"", instructions: defaultCleanupInstructions, model: model, apiKey: "secret")
            XCTAssertEqual(request.url?.absoluteString, "https://generativelanguage.googleapis.com/v1beta/models/\(model.rawValue):generateContent")
            XCTAssertEqual(request.value(forHTTPHeaderField: "x-goog-api-key"), "secret")
            let json = try JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as! NSDictionary
            XCTAssertEqual(json, [
                "systemInstruction": ["parts": [["text": defaultCleanupInstructions]]],
                "contents": [["role": "user", "parts": [["text": "hi \"there\""]]]],
                "generationConfig": ["thinkingConfig": ["thinkingLevel": level]],
            ] as NSDictionary)
        }
    }

    // MARK: History

    func testHistoryRoundTripAndDamage() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = HistoryFile(url: folder.appendingPathComponent("history.jsonl"))
        XCTAssertEqual(try file.load(), [])
        let a = HistoryEntry(result: DictationResult(raw: "um a\nb", cleaned: "A\nB"), app: "Notes")
        let b = HistoryEntry(result: DictationResult(raw: "b", cleanupProblem: "offline"), app: nil)
        try file.append(a)
        // A write that was cut off must not take the next entry down with it.
        let handle = try FileHandle(forWritingTo: file.url)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(#"{"id":"#.utf8))
        try handle.close()
        try file.append(b)
        XCTAssertEqual(try file.load(), [a, b])
        XCTAssertEqual([a.pasted, b.pasted], ["A\nB", "b"])
        try file.replace(with: [b])
        XCTAssertEqual(try file.load(), [b])
        let mode = try FileManager.default.attributesOfItem(atPath: file.url.path)[.posixPermissions] as? NSNumber
        XCTAssertEqual(mode?.intValue, 0o600)
    }

    // MARK: Hold to talk

    func testHoldToTalk() {
        func actions(_ events: [(HoldToTalk.Event, TimeInterval)]) -> [HoldToTalk.Action] {
            var state = HoldToTalk()
            return events.compactMap { state.handle($0.0, at: $0.1) }
        }
        XCTAssertEqual(actions([(.fnDown, 0), (.fnUp, 2)]), [.start, .stop])
        XCTAssertEqual(actions([(.fnDown, 0), (.fnUp, 0.1)]), [.start, .cancel])
        XCTAssertEqual(actions([(.fnDown, 0), (.otherKey, 1), (.otherKey, 1.1), (.fnUp, 2)]), [.start, .cancel])
        XCTAssertEqual(actions([(.fnDown, 0), (.interrupted, 1), (.fnUp, 2)]), [.start, .stop])
        XCTAssertEqual(actions([(.otherKey, 0), (.fnUp, 1)]), [])
    }
}
