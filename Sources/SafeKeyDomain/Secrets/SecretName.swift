import Foundation

public struct SecretName: Hashable, Comparable {
    public let service: String
    public let account: String

    public init?(service: String, account: String) {
        guard SecretName.isValidPart(service), SecretName.isValidPart(account) else { return nil }
        self.service = service
        self.account = account
    }

    public static func isValidPart(_ part: String) -> Bool {
        part.range(of: "^[A-Za-z0-9._@:/][A-Za-z0-9._@:/-]*$", options: .regularExpression) != nil
    }

    public static func < (left: SecretName, right: SecretName) -> Bool {
        (left.service, left.account) < (right.service, right.account)
    }
}
