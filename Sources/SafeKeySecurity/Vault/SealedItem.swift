import CryptoKit
import Foundation
import SafeKeyDomain

struct SealedItem {
    let name: SecretName
    let secret: String

    func sealed(with key: SymmetricKey) throws -> Data {
        let plainBytes = Data("\(name.service)\n\(name.account)\n\(secret)".utf8)
        guard let sealedBytes = try AES.GCM.seal(plainBytes, using: key).combined else {
            throw VaultError.sealingFailed
        }
        return sealedBytes
    }

    init(name: SecretName, secret: String) {
        self.name = name
        self.secret = secret
    }

    init(opening sealedBytes: Data, with key: SymmetricKey) throws {
        guard let sealedBox = try? AES.GCM.SealedBox(combined: sealedBytes),
              let plainBytes = try? AES.GCM.open(sealedBox, using: key)
        else { throw VaultError.itemWasChangedOutsideSafeKey }
        let parts = String(decoding: plainBytes, as: UTF8.self).split(separator: "\n", maxSplits: 2, omittingEmptySubsequences: false)
        guard parts.count == 3 else { throw VaultError.itemWasChangedOutsideSafeKey }
        guard let sealedName = SecretName(service: String(parts[0]), account: String(parts[1])) else {
            throw VaultError.itemWasChangedOutsideSafeKey
        }
        name = sealedName
        secret = String(parts[2])
    }

    init(opening sealedBytes: Data, expecting expectedName: SecretName, with key: SymmetricKey) throws {
        try self.init(opening: sealedBytes, with: key)
        guard name == expectedName else { throw VaultError.itemWasChangedOutsideSafeKey }
    }
}
