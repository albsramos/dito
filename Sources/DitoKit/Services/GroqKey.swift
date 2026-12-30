#if os(macOS)
import Foundation
import Security

/// Where the key for Groq is kept.
protocol GroqKeyKeeping: Sendable {
    /// Doesn't read the key, so macOS never has to ask.
    var isSaved: Bool { get }
    func read() -> String?
    func save(_ key: String) throws
    /// Does nothing if there's no key.
    func remove() throws
}

/// Keeps the key in the Keychain, never in Dito's settings or files.
struct GroqKeychain: GroqKeyKeeping {
    private var item: [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "com.albsramos.dito.groq", kSecAttrAccount: "api-key"]
    }

    var isSaved: Bool { SecItemCopyMatching(item as CFDictionary, nil) == errSecSuccess }

    func read() -> String? {
        var found: CFTypeRef?
        let query = item.merging([kSecReturnData: true]) { $1 }
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func save(_ key: String) throws {
        // Replaced, not changed, so the item belongs to the copy of Dito that saved it last.
        try remove()
        let new = item.merging([kSecValueData: Data(key.utf8), kSecAttrLabel: "Dito: Groq API key"]) { $1 }
        try check(SecItemAdd(new as CFDictionary, nil))
    }

    func remove() throws {
        var status = SecItemDelete(item as CFDictionary)
        // Saved by an earlier version of Dito. macOS lets only the older call delete that.
        if status == errSecInvalidOwnerEdit { status = removeOlder() }
        if status != errSecItemNotFound { try check(status) }
    }

    private func removeOlder() -> OSStatus {
        var found: CFTypeRef?
        let status = SecItemCopyMatching(item.merging([kSecReturnRef: true]) { $1 } as CFDictionary, &found)
        guard status == errSecSuccess, let found, CFGetTypeID(found) == SecKeychainItemGetTypeID() else { return status }
        return SecKeychainItemDelete(found as! SecKeychainItem)
    }

    private func check(_ status: OSStatus) throws {
        if status != errSecSuccess { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
    }
}
#endif
