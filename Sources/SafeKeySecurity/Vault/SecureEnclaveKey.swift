import CryptoKit
import Foundation
import LocalAuthentication

struct SecureEnclaveKey {
    let blob: Data

    static var chipIsAvailable: Bool { SecureEnclave.isAvailable }

    static func createNeedingFingerprint() throws -> SecureEnclaveKey {
        try create(accessControl: [.privateKeyUsage, .biometryCurrentSet])
    }

    static func create(accessControl accessFlags: SecAccessControlCreateFlags) throws -> SecureEnclaveKey {
        var creationError: Unmanaged<CFError>?
        guard let fingerprintOnlyAccess = SecAccessControlCreateWithFlags(
            nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, accessFlags, &creationError
        ) else {
            throw VaultError.chipRefusedTheKey(String(describing: creationError?.takeRetainedValue()))
        }
        do {
            return SecureEnclaveKey(blob: try SecureEnclave.P256.KeyAgreement.PrivateKey(accessControl: fingerprintOnlyAccess).dataRepresentation)
        } catch {
            throw VaultError.chipRefusedTheKey(error.localizedDescription)
        }
    }

    static let pointWhosePrivateKeyNobodyKnows: P256.KeyAgreement.PublicKey = {
        var attempt = 0
        while true {
            let candidateX = Data(SHA256.hash(data: Data("safeKey fixed point \(attempt)".utf8)))
            if let point = try? P256.KeyAgreement.PublicKey(compressedRepresentation: Data([0x02]) + candidateX) { return point }
            attempt += 1
        }
    }()

    func sharedSecretWithFixedPoint(through context: LAContext) throws -> SharedSecret {
        try SecureEnclave.P256.KeyAgreement.PrivateKey(dataRepresentation: blob, authenticationContext: context)
            .sharedSecretFromKeyAgreement(with: SecureEnclaveKey.pointWhosePrivateKeyNobodyKnows)
    }

    var worksWithoutFingerprint: Bool {
        let contextThatMayNotAsk = LAContext()
        contextThatMayNotAsk.interactionNotAllowed = true
        return (try? sharedSecretWithFixedPoint(through: contextThatMayNotAsk)) != nil
    }

    func masterKey(unlockedBy authenticatedContext: LAContext) throws -> SymmetricKey {
        guard !worksWithoutFingerprint else { throw VaultError.chipKeyWorksWithoutFingerprint }
        do {
            return try sharedSecretWithFixedPoint(through: authenticatedContext).hkdfDerivedSymmetricKey(
                using: SHA256.self, salt: Data("safeKey master key".utf8), sharedInfo: Data(), outputByteCount: 32
            )
        } catch {
            throw VaultError.chipRefusedTheKey(error.localizedDescription)
        }
    }
}
