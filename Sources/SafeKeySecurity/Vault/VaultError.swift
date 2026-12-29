import Foundation
import Security

public enum VaultError: Error, Equatable, CustomStringConvertible {
    case noSuchItem
    case notEntitled
    case valueDidNotReadBack
    case keychain(OSStatus)

    init(status: OSStatus) {
        switch status {
        case errSecItemNotFound: self = .noSuchItem
        case errSecMissingEntitlement: self = .notEntitled
        default: self = .keychain(status)
        }
    }

    public var description: String {
        switch self {
        case .noSuchItem: return "no such item"
        case .notEntitled: return "this build has no Keychain entitlement. Build the signed app with: make install"
        case .valueDidNotReadBack: return "the stored value did not read back"
        case .keychain(let status):
            return "the Keychain refused: \(status) \(SecCopyErrorMessageString(status, nil) as String? ?? "")"
        }
    }
}
