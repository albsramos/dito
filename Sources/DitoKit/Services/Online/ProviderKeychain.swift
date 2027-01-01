#if os(macOS)
import Foundation
import Security

/// Keeps the keys in the Keychain, never in Dito's settings or files.
struct ProviderKeychain: KeyKeeping {
    private func item(_ provider: Provider) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "com.albsramos.dito.\(provider.rawValue)", kSecAttrAccount: "api-key"]
    }

    func isSaved(_ provider: Provider) -> Bool { SecItemCopyMatching(item(provider) as CFDictionary, nil) == errSecSuccess }

    func read(_ provider: Provider) -> String? {
        var found: CFTypeRef?
        let query = item(provider).merging([kSecReturnData: true]) { $1 }
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func save(_ key: String, for provider: Provider) throws {
        // Replaced, not changed, so the item belongs to the copy of Dito that saved it last.
        try remove(provider)
        let name = provider == .custom ? "custom endpoint" : provider.title
        let new = item(provider).merging([kSecValueData: Data(key.utf8), kSecAttrLabel: "Dito: \(name) API key"]) { $1 }
        try check(SecItemAdd(new as CFDictionary, nil))
    }

    func remove(_ provider: Provider) throws {
        var status = SecItemDelete(item(provider) as CFDictionary)
        // Saved by an earlier version of Dito. macOS lets only the older call delete that.
        if status == errSecInvalidOwnerEdit { status = removeOlder(provider) }
        if status != errSecItemNotFound { try check(status) }
    }

    private func removeOlder(_ provider: Provider) -> OSStatus {
        var found: CFTypeRef?
        let status = SecItemCopyMatching(item(provider).merging([kSecReturnRef: true]) { $1 } as CFDictionary, &found)
        guard status == errSecSuccess, let found, CFGetTypeID(found) == SecKeychainItemGetTypeID() else { return status }
        return SecKeychainItemDelete(found as! SecKeychainItem)
    }

    private func check(_ status: OSStatus) throws {
        if status != errSecSuccess { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
    }
}
#endif
