import Foundation
import Security

/// The API key, kept in the Keychain and shared with the keyboard through the App Group. Never leaves this device.
enum ClaudeKey {
    private static var query: [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "claude-api-key", kSecAttrAccessGroup: AppGroup.id]
    }

    static func load() -> String? {
        var item: CFTypeRef?
        let search = query.merging([kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult static func save(_ key: String) -> Bool {
        delete()
        let item = query.merging([
            kSecValueData: Data(key.utf8), kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]) { $1 }
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    static func delete() { SecItemDelete(query as CFDictionary) }
}
