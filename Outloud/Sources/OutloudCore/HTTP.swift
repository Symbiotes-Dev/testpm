import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum ServiceError: LocalizedError, Equatable {
    case badKey(service: String)
    case http(service: String, status: Int, message: String)
    case network(service: String, message: String)
    case badResponse(service: String, message: String)

    public var errorDescription: String? {
        switch self {
        case .badKey(let service): return "\(service) rejected the API key"
        case .http(let service, 429, _): return "\(service) quota or rate limit reached"
        case .http(let service, let status, let message):
            return message.isEmpty ? "\(service) error \(status)" : "\(service) error \(status): \(message)"
        case .network(let service, let message): return "Couldn't reach \(service): \(message)"
        case .badResponse(let service, let message): return "\(service): \(message)"
        }
    }
}

/// Sends a request, retrying once if the connection dropped or the server hiccuped.
func send(_ request: URLRequest, service: String, session: URLSession) async throws -> (Data, Int) {
    var attempt = 0
    while true {
        attempt += 1
        do {
            let (data, response) = try await session.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status >= 500, attempt == 1 {
                try await Task.sleep(nanoseconds: 250_000_000)
                continue
            }
            return (data, status)
        } catch let error as URLError {
            // A pooled connection that the server already closed shows up as this; retry at once.
            if error.code == .networkConnectionLost, attempt == 1 { continue }
            throw ServiceError.network(service: service, message: error.localizedDescription)
        }
    }
}
