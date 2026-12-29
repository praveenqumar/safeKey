import SafeKeyDomain
import Security
import Testing

@testable import SafeKeySecurity

@Test func aProcessWithoutTheEntitlementGetsANamedErrorAndNotAnEmptyVault() {
    let name = SecretName(service: "sentry", account: "prod")!
    #expect(throws: VaultError.notEntitled) { try Vault().contains(name) }
    #expect(throws: VaultError.notEntitled) { try Vault().isEmpty() }
    #expect(throws: VaultError.notEntitled) { try Vault().delete(name) }
}

@Test func keychainStatusMapsToANamedError() {
    #expect(VaultError(status: errSecItemNotFound) == .noSuchItem)
    #expect(VaultError(status: errSecMissingEntitlement) == .notEntitled)
    #expect(VaultError(status: errSecAuthFailed) == .keychain(errSecAuthFailed))
}
