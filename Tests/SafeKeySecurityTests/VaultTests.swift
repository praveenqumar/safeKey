import SafeKeyDomain
@testable import SafeKeySecurity
import Security
import Testing

@Test func aProcessWithoutTheEntitlementSeesNoItemsAndCannotDelete() throws {
    let name = SecretName(service: "sentry", account: "prod")!
    #expect(try !Vault().contains(name))
    #expect(try Vault().isEmpty())
    #expect(throws: VaultError.notEntitled) { try Vault().delete(name) }
}

@Test func keychainStatusMapsToANamedError() {
    #expect(VaultError(status: errSecItemNotFound) == .noSuchItem)
    #expect(VaultError(status: errSecMissingEntitlement) == .notEntitled)
    #expect(VaultError(status: errSecAuthFailed) == .keychain(errSecAuthFailed))
}
