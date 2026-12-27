import Foundation
import OutloudCore

@MainActor
final class HistoryStore: ObservableObject {
    /// Oldest first.
    @Published private(set) var entries: [HistoryEntry] = []
    @Published private(set) var problem: String?

    private let file = HistoryFile(url: URL.applicationSupportDirectory.appending(path: "Outloud/history.jsonl"))

    init() { attempt { entries = try file.load() } }

    func add(_ entry: HistoryEntry) {
        entries.append(entry)
        attempt { try file.append(entry) }
    }

    func delete(_ entry: HistoryEntry) {
        entries.removeAll { $0.id == entry.id }
        attempt { try file.replace(with: entries) }
    }

    func clear() {
        entries = []
        attempt { try file.replace(with: []) }
    }

    private func attempt(_ work: () throws -> Void) {
        do { try work(); problem = nil } catch { problem = "History couldn't be saved or read: \(error.localizedDescription)" }
    }
}
