public enum VaultError: Error, Equatable, CustomStringConvertible {
    case chipKeyWorksWithoutFingerprint
    case chipKeyMissing
    case chipRefusedTheKey(String)
    case noSuchItem
    case fileUnreadable(String)
    case sealingFailed
    case itemWasChangedOutsideSafeKey
    case keyOpensNoExistingItem

    public var description: String {
        switch self {
        case .chipKeyWorksWithoutFingerprint: return "the chip key works without a fingerprint, so the storage was tampered with"
        case .chipKeyMissing: return "the chip key file is missing, so the stored items cannot be opened"
        case .chipRefusedTheKey(let reason): return "the Secure Enclave refused: \(reason)"
        case .noSuchItem: return "no such item"
        case .fileUnreadable(let fileName): return "cannot read the file \(fileName)"
        case .sealingFailed: return "the value was not encrypted"
        case .itemWasChangedOutsideSafeKey: return "the item was changed outside safeKey, or it belongs to another chip key"
        case .keyOpensNoExistingItem: return "the chip key opens none of the stored items, so it was replaced. Nothing was stored"
        }
    }
}
