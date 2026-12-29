import CryptoKit
import Foundation
import SafeKeyDomain
@testable import SafeKeySecurity
import Testing

func emptyTemporaryVault() -> Vault {
    Vault(folder: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
}

let sentryDev = SecretName(service: "sentry", account: "dev")!

@Test func vaultFileNamesHideTheSecretNames() {
    let vault = emptyTemporaryVault()
    #expect(!vault.itemFile(for: sentryProd).lastPathComponent.contains("sentry"))
    #expect(vault.itemFile(for: SecretName(service: "a", account: "b/c")!) != vault.itemFile(for: SecretName(service: "a/b", account: "c")!))
}

@Test func emptyVaultContainsNothing() throws {
    let vault = emptyTemporaryVault()
    #expect(try vault.isEmpty())
    #expect(!vault.contains(sentryProd))
}

@Test func vaultFilesAreForTheOwnerOnly() throws {
    let vault = emptyTemporaryVault()
    let file = vault.itemFile(for: sentryProd)
    try vault.writeForOwnerOnly(Data("x".utf8), to: file)
    #expect(try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int == 0o600)
    #expect(try FileManager.default.attributesOfItem(atPath: vault.itemsFolder.path)[.posixPermissions] as? Int == 0o700)
}

@Test func storeReadListAndDeleteRoundTrip() throws {
    let vault = emptyTemporaryVault()
    let key = SymmetricKey(size: .bits256)
    try vault.store("first", as: sentryProd, with: key)
    try vault.store("second", as: sentryDev, with: key)
    try vault.store("replaced", as: sentryProd, with: key)
    #expect(try vault.read([sentryProd, sentryDev], with: key) == [sentryProd: "replaced", sentryDev: "second"])
    #expect(try vault.listing(with: key).names == [sentryDev, sentryProd])
    try vault.delete(sentryDev)
    #expect(!vault.contains(sentryDev))
    #expect(throws: VaultError.noSuchItem) { try vault.read([sentryDev], with: key) }
}

@Test func renamedAndChangedItemFilesAreRejected() throws {
    let vault = emptyTemporaryVault()
    let key = SymmetricKey(size: .bits256)
    try vault.store("value", as: sentryProd, with: key)
    try FileManager.default.copyItem(at: vault.itemFile(for: sentryProd), to: vault.itemFile(for: sentryDev))
    #expect(throws: VaultError.itemWasChangedOutsideSafeKey) { try vault.read([sentryDev], with: key) }
    try Data("forged".utf8).write(to: vault.itemFile(for: sentryProd))
    #expect(throws: VaultError.itemWasChangedOutsideSafeKey) { try vault.read([sentryProd], with: key) }
    #expect(try vault.listing(with: key).unreadableFileNames.count == 1)
}

@Test func unreadableItemsFolderIsAnErrorAndNotAnEmptyVault() throws {
    let vault = emptyTemporaryVault()
    try vault.store("value", as: sentryProd, with: SymmetricKey(size: .bits256))
    try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: vault.itemsFolder.path)
    #expect(throws: VaultError.self) { try vault.isEmpty() }
    try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: vault.itemsFolder.path)
}

@Test func storeRefusesAKeyThatOpensNoExistingItem() throws {
    let vault = emptyTemporaryVault()
    try vault.store("value", as: sentryProd, with: SymmetricKey(size: .bits256))
    #expect(throws: VaultError.keyOpensNoExistingItem) {
        try vault.store("attacker-visible", as: sentryDev, with: SymmetricKey(size: .bits256))
    }
    #expect(!vault.contains(sentryDev))
}

@Test func readNeverCreatesAChipKeyAndStoreCreatesItOnlyInAnEmptyVault() throws {
    let emptyVault = emptyTemporaryVault()
    #expect(throws: VaultError.chipKeyMissing) { try emptyVault.masterKey(unlockedBy: contextThatMayNotAsk) }
    #expect(!FileManager.default.fileExists(atPath: emptyVault.chipKeyFile.path))

    let vaultThatLostItsChipKey = emptyTemporaryVault()
    try vaultThatLostItsChipKey.store("value", as: sentryProd, with: SymmetricKey(size: .bits256))
    #expect(throws: VaultError.chipKeyMissing) {
        try vaultThatLostItsChipKey.masterKey(unlockedBy: contextThatMayNotAsk, creatingChipKeyIfTheVaultIsNew: true)
    }
    #expect(!FileManager.default.fileExists(atPath: vaultThatLostItsChipKey.chipKeyFile.path))
}
