import Foundation
import LocalAuthentication
import SafeKeyDomain
import Security

public struct Vault {
    public init() {}

    static func firstKeychainAccessGroupOfThisProgram() -> String? {
        guard let thisProgram = SecTaskCreateFromSelf(nil) else { return nil }
        let groups = SecTaskCopyValueForEntitlement(thisProgram, "keychain-access-groups" as CFString, nil) as? [String]
        return groups?.first
    }

    func query(for name: SecretName?) throws -> [String: Any] {
        guard let accessGroup = Vault.firstKeychainAccessGroupOfThisProgram() else { throw VaultError.notEntitled }
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecUseDataProtectionKeychain as String: true,
            kSecAttrAccessGroup as String: accessGroup,
        ]
        if let name {
            query[kSecAttrService as String] = name.service
            query[kSecAttrAccount as String] = name.account
        }
        return query
    }

    func anItemMatches(_ query: [String: Any]) throws -> Bool {
        let contextThatMayNotAsk = LAContext()
        contextThatMayNotAsk.interactionNotAllowed = true
        var lookup = query
        lookup[kSecUseAuthenticationContext as String] = contextThatMayNotAsk
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        let status = SecItemCopyMatching(lookup as CFDictionary, nil)
        switch status {
        case errSecSuccess, errSecInteractionNotAllowed: return true
        case errSecItemNotFound: return false
        default: throw VaultError(status: status)
        }
    }

    public func contains(_ name: SecretName) throws -> Bool {
        try anItemMatches(query(for: name))
    }

    public func isEmpty() throws -> Bool {
        try !anItemMatches(query(for: nil))
    }

    func accessOnlyWithACurrentFingerprint() throws -> SecAccessControl {
        var creationError: Unmanaged<CFError>?
        guard
            let access = SecAccessControlCreateWithFlags(
                nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, .biometryCurrentSet, &creationError
            )
        else {
            let reason = creationError.map { OSStatus(truncatingIfNeeded: CFErrorGetCode($0.takeRetainedValue())) } ?? errSecParam
            throw VaultError.keychain(reason)
        }
        return access
    }

    public func store(_ secret: String, as name: SecretName, unlockedBy authenticatedContext: LAContext) throws {
        let secretBytes = Data(secret.utf8)
        let status: OSStatus
        if try contains(name) {
            var existing = try query(for: name)
            existing[kSecUseAuthenticationContext as String] = authenticatedContext
            status = SecItemUpdate(existing as CFDictionary, [kSecValueData as String: secretBytes] as CFDictionary)
        } else {
            var new = try query(for: name)
            new[kSecValueData as String] = secretBytes
            new[kSecAttrAccessControl as String] = try accessOnlyWithACurrentFingerprint()
            status = SecItemAdd(new as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw VaultError(status: status) }
        guard try read(name, unlockedBy: authenticatedContext) == secret else { throw VaultError.valueDidNotReadBack }
    }

    public func read(_ name: SecretName, unlockedBy authenticatedContext: LAContext) throws -> String {
        var lookup = try query(for: name)
        lookup[kSecReturnData as String] = true
        lookup[kSecUseAuthenticationContext as String] = authenticatedContext
        var found: CFTypeRef?
        let status = SecItemCopyMatching(lookup as CFDictionary, &found)
        guard status == errSecSuccess, let secretBytes = found as? Data else { throw VaultError(status: status) }
        return String(decoding: secretBytes, as: UTF8.self)
    }

    public func read(_ names: [SecretName], unlockedBy authenticatedContext: LAContext) throws -> [SecretName: String] {
        var secrets: [SecretName: String] = [:]
        for name in Set(names) {
            secrets[name] = try read(name, unlockedBy: authenticatedContext)
        }
        return secrets
    }

    public func delete(_ name: SecretName) throws {
        let status = SecItemDelete(try query(for: name) as CFDictionary)
        guard status == errSecSuccess else { throw VaultError(status: status) }
    }

    public func names(unlockedBy authenticatedContext: LAContext) throws -> [SecretName] {
        var lookup = try query(for: nil)
        lookup[kSecReturnAttributes as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitAll
        lookup[kSecUseAuthenticationContext as String] = authenticatedContext
        var found: CFTypeRef?
        let status = SecItemCopyMatching(lookup as CFDictionary, &found)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let items = found as? [[String: Any]] else { throw VaultError(status: status) }
        return items.compactMap { item in
            guard let service = item[kSecAttrService as String] as? String,
                let account = item[kSecAttrAccount as String] as? String
            else { return nil }
            return SecretName(service: service, account: account)
        }.sorted()
    }
}
