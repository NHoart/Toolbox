import Foundation
import Security

/// Stores SSH passwords and private keys in the system Keychain, one item per
/// saved device. Nothing secret is written to UserDefaults.
enum WakeKeychain {
    private static let service = "com.noahsapps.Toolbox.wol-shutdown"

    private static func baseQuery(for id: UUID) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id.uuidString,
        ]
    }

    static func saveSecret(_ secret: String, for id: UUID) throws {
        var query = baseQuery(for: id)
        SecItemDelete(query as CFDictionary)

        query[kSecValueData as String] = Data(secret.utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            let message = SecCopyErrorMessageString(status, nil) as String? ?? "Keychain error \(status)"
            throw NSError(domain: NSOSStatusErrorDomain,
                          code: Int(status),
                          userInfo: [NSLocalizedDescriptionKey: message])
        }
    }

    static func readSecret(for id: UUID) -> String? {
        var query = baseQuery(for: id)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func deleteSecret(for id: UUID) {
        SecItemDelete(baseQuery(for: id) as CFDictionary)
    }
}
