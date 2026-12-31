import Foundation
import Security

/// The API keys, kept in the Keychain and shared with the keyboard through the App Group. They never leave this
/// device except in requests to the company they belong to.
enum APIKey {
    static func load(_ provider: Provider) -> String? {
        var item: CFTypeRef?
        let search = query(provider).merging([kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult static func save(_ key: String, for provider: Provider) -> Bool {
        delete(provider)
        let item = query(provider).merging([
            kSecValueData: Data(key.utf8), kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]) { $1 }
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    static func delete(_ provider: Provider) { SecItemDelete(query(provider) as CFDictionary) }

    private static func query(_ provider: Provider) -> [CFString: Any] {
        var service = provider == .claude ? "claude-api-key" : "openai-api-key"
        #if DEBUG
        if AppGroup.isDemo { service += "-demo" } // UI tests never touch the real keys
        #endif
        return [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccessGroup: AppGroup.id]
    }
}
