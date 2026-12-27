import Foundation
import Security

/// API keys live in the login Keychain, encrypted by macOS.
enum Keychain {
    enum Item: String { case elevenLabs = "ElevenLabs API key", gemini = "Gemini API key" }

    private static func query(_ item: Item) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "com.outloud.app", kSecAttrAccount: item.rawValue]
    }

    static func read(_ item: Item) -> String {
        var query = query(item)
        query[kSecReturnData] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    /// Saving an empty string removes the key.
    static func save(_ value: String, as item: Item) throws {
        var status: OSStatus
        if value.isEmpty {
            status = SecItemDelete(query(item) as CFDictionary)
            if status == errSecItemNotFound { status = errSecSuccess }
        } else {
            let data = [kSecValueData: Data(value.utf8)] as [CFString: Any]
            status = SecItemUpdate(query(item) as CFDictionary, data as CFDictionary)
            if status == errSecItemNotFound {
                status = SecItemAdd(query(item).merging(data) { $1 } as CFDictionary, nil)
            }
        }
        guard status == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
    }
}
