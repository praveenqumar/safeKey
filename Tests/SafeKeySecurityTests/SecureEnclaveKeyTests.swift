import LocalAuthentication
@testable import SafeKeySecurity
import Testing

let contextThatMayNotAsk: LAContext = {
    let context = LAContext()
    context.interactionNotAllowed = true
    return context
}()

@Test func fixedPointNeverChangesBecauseEveryVaultDependsOnIt() {
    let pointAsHex = SecureEnclaveKey.pointWhosePrivateKeyNobodyKnows().rawRepresentation.map { String(format: "%02x", $0) }.joined()
    #expect(pointAsHex == "f0b0f8ea9cd14578b9a59322f5743d0880a5b7065bd489c983d175a92181af3271d367d9a0be34318aa770e20b94472275a75fecfe33c44f146c94f973772e82")
}

@Test(.enabled(if: SecureEnclaveKey.chipIsAvailable))
func keyThatNeedsAFingerprintRefusesToWorkWithoutOne() throws {
    let key = try SecureEnclaveKey.createNeedingFingerprint()
    #expect(!key.worksWithoutFingerprint)
    #expect(throws: VaultError.self) { try key.masterKey(unlockedBy: contextThatMayNotAsk) }
}

@Test(.enabled(if: SecureEnclaveKey.chipIsAvailable))
func keyWithoutAccessControlIsReportedAsTampering() throws {
    let weakKey = try SecureEnclaveKey.create(accessFlags: [.privateKeyUsage])
    #expect(weakKey.worksWithoutFingerprint)
    #expect(throws: VaultError.chipKeyWorksWithoutFingerprint) { try weakKey.masterKey(unlockedBy: contextThatMayNotAsk) }
}
