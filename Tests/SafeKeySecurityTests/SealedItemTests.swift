import CryptoKit
import Foundation
import SafeKeyDomain
@testable import SafeKeySecurity
import Testing

let sentryProd = SecretName(service: "sentry", account: "prod")!

@Test func sealedItemOpensOnlyUnchangedWithTheSameKeyAndName() throws {
    let key = SymmetricKey(size: .bits256)
    let sealedBytes = try SealedItem(name: sentryProd, secret: "dummy\nsecret").sealed(with: key)
    #expect(try SealedItem(opening: sealedBytes, expecting: sentryProd, with: key).secret == "dummy\nsecret")
    #expect(try SealedItem(opening: sealedBytes, with: key).name == sentryProd)
    var changedBytes = sealedBytes
    changedBytes[changedBytes.count - 1] ^= 1
    #expect(throws: VaultError.self) { try SealedItem(opening: changedBytes, with: key) }
    #expect(throws: VaultError.self) {
        try SealedItem(opening: sealedBytes, expecting: SecretName(service: "sentry", account: "dev")!, with: key)
    }
    #expect(throws: VaultError.self) { try SealedItem(opening: sealedBytes, with: SymmetricKey(size: .bits256)) }
}

@Test func sealedBytesDoNotShowTheNameOrTheSecret() throws {
    let sealedBytes = try SealedItem(name: sentryProd, secret: "dummy-secret").sealed(with: SymmetricKey(size: .bits256))
    let visibleText = String(decoding: sealedBytes, as: UTF8.self)
    #expect(!visibleText.contains("sentry"))
    #expect(!visibleText.contains("dummy-secret"))
}
