import CryptoKit
import Foundation
import LocalAuthentication
import SafeKeyDomain

public struct VaultListing {
    public let names: [SecretName]
    public let unreadableFileNames: [String]
}

public struct Vault {
    let folder: URL
    let itemFileExtension = "sealed"

    public static let folderInApplicationSupport = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/safeKey")

    public init(folder: URL = Vault.folderInApplicationSupport) {
        self.folder = folder
    }

    var chipKeyFile: URL { folder.appendingPathComponent("chip-key.bin") }
    var itemsFolder: URL { folder.appendingPathComponent("items") }

    func itemFile(for name: SecretName) -> URL {
        let digestOfName = SHA256.hash(data: Data("\(name.service)\n\(name.account)".utf8)).map { String(format: "%02x", $0) }.joined()
        return itemsFolder.appendingPathComponent(digestOfName).appendingPathExtension(itemFileExtension)
    }

    func itemFiles() throws -> [URL] {
        guard FileManager.default.fileExists(atPath: itemsFolder.path) else { return [] }
        guard let files = try? FileManager.default.contentsOfDirectory(at: itemsFolder, includingPropertiesForKeys: nil) else {
            throw VaultError.fileUnreadable(itemsFolder.lastPathComponent)
        }
        return files.filter { $0.pathExtension == itemFileExtension }
    }

    public func isEmpty() throws -> Bool { try itemFiles().isEmpty }

    public func contains(_ name: SecretName) -> Bool {
        FileManager.default.fileExists(atPath: itemFile(for: name).path)
    }

    func writeForOwnerOnly(_ bytes: Data, to file: URL) throws {
        try FileManager.default.createDirectory(at: itemsFolder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try bytes.write(to: file, options: [.atomic])
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    }

    func chipKey(creatingItIfTheVaultIsNew mayCreate: Bool) throws -> SecureEnclaveKey {
        if FileManager.default.fileExists(atPath: chipKeyFile.path) {
            guard let blob = try? Data(contentsOf: chipKeyFile) else { throw VaultError.fileUnreadable(chipKeyFile.lastPathComponent) }
            return SecureEnclaveKey(blob: blob)
        }
        guard mayCreate, try isEmpty() else { throw VaultError.chipKeyMissing }
        let newKey = try SecureEnclaveKey.createNeedingFingerprint()
        try writeForOwnerOnly(newKey.blob, to: chipKeyFile)
        return newKey
    }

    func masterKey(unlockedBy authenticatedContext: LAContext, creatingChipKeyIfTheVaultIsNew mayCreate: Bool = false) throws -> SymmetricKey {
        try chipKey(creatingItIfTheVaultIsNew: mayCreate).masterKey(unlockedBy: authenticatedContext)
    }

    func opens(_ file: URL, with key: SymmetricKey) -> Bool {
        guard let sealedBytes = try? Data(contentsOf: file) else { return false }
        return (try? SealedItem(opening: sealedBytes, with: key)) != nil
    }

    func store(_ secret: String, as name: SecretName, with key: SymmetricKey) throws {
        let existingFiles = try itemFiles()
        guard existingFiles.isEmpty || existingFiles.contains(where: { opens($0, with: key) }) else {
            throw VaultError.keyOpensNoExistingItem
        }
        try writeForOwnerOnly(SealedItem(name: name, secret: secret).sealed(with: key), to: itemFile(for: name))
    }

    func read(_ names: [SecretName], with key: SymmetricKey) throws -> [SecretName: String] {
        var secrets: [SecretName: String] = [:]
        for name in Set(names) {
            let file = itemFile(for: name)
            guard FileManager.default.fileExists(atPath: file.path) else { throw VaultError.noSuchItem }
            guard let sealedBytes = try? Data(contentsOf: file) else { throw VaultError.fileUnreadable(file.lastPathComponent) }
            secrets[name] = try SealedItem(opening: sealedBytes, expecting: name, with: key).secret
        }
        return secrets
    }

    func listing(with key: SymmetricKey) throws -> VaultListing {
        var names: [SecretName] = []
        var unreadableFileNames: [String] = []
        for file in try itemFiles() {
            if let sealedBytes = try? Data(contentsOf: file), let item = try? SealedItem(opening: sealedBytes, with: key) {
                names.append(item.name)
            } else {
                unreadableFileNames.append(file.lastPathComponent)
            }
        }
        return VaultListing(names: names.sorted(), unreadableFileNames: unreadableFileNames.sorted())
    }

    public func store(_ secret: String, as name: SecretName, unlockedBy authenticatedContext: LAContext) throws {
        try store(secret, as: name, with: masterKey(unlockedBy: authenticatedContext, creatingChipKeyIfTheVaultIsNew: true))
    }

    public func read(_ names: [SecretName], unlockedBy authenticatedContext: LAContext) throws -> [SecretName: String] {
        try read(names, with: masterKey(unlockedBy: authenticatedContext))
    }

    public func read(_ name: SecretName, unlockedBy authenticatedContext: LAContext) throws -> String {
        guard let secret = try read([name], unlockedBy: authenticatedContext)[name] else { throw VaultError.noSuchItem }
        return secret
    }

    public func delete(_ name: SecretName) throws {
        try FileManager.default.removeItem(at: itemFile(for: name))
    }

    public func listing(unlockedBy authenticatedContext: LAContext) throws -> VaultListing {
        try listing(with: masterKey(unlockedBy: authenticatedContext))
    }
}
