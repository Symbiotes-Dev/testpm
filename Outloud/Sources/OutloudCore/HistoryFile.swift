import Foundation

public struct HistoryEntry: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var date: Date
    public var raw: String
    public var cleaned: String?
    public var cleanupProblem: String?
    public var app: String?

    /// What actually landed in the user's document.
    public var pasted: String { cleaned ?? raw }

    public init(id: UUID = UUID(), date: Date = Date(), result: DictationResult, app: String?) {
        self.id = id
        self.date = date
        self.raw = result.raw
        self.cleaned = result.cleaned
        self.cleanupProblem = result.cleanupProblem
        self.app = app
    }
}

/// One JSON object per line, oldest first, so adding an entry never rewrites the file.
public struct HistoryFile {
    public let url: URL

    public init(url: URL) { self.url = url }

    public func load() throws -> [HistoryEntry] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let decoder = JSONDecoder()
        // Skip a damaged line rather than losing everything else.
        return try Data(contentsOf: url).split(separator: UInt8(ascii: "\n"))
            .compactMap { try? decoder.decode(HistoryEntry.self, from: $0) }
    }

    public func append(_ entry: HistoryEntry) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return try replace(with: [entry]) }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.seekToEnd()
        // The leading newline keeps this entry intact if the last write was cut off.
        try handle.write(contentsOf: Data("\n".utf8) + JSONEncoder().encode(entry) + Data("\n".utf8))
    }

    public func replace(with entries: [HistoryEntry]) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        var data = Data()
        for entry in entries { data.append(try encoder.encode(entry) + Data("\n".utf8)) }
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
