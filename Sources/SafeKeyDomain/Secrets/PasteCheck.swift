import Foundation

public enum PasteProblem: Equatable {
    case empty
    case hasSpaceOrLineBreak
    case doesNotStartWith(String)
}

public enum PasteCheck {
    public static func problem(in secret: String, expectedPrefix: String?, allowSpaces: Bool) -> PasteProblem? {
        if secret.isEmpty { return .empty }
        if !allowSpaces, secret.rangeOfCharacter(from: .whitespacesAndNewlines) != nil { return .hasSpaceOrLineBreak }
        if let expectedPrefix, !secret.hasPrefix(expectedPrefix) { return .doesNotStartWith(expectedPrefix) }
        return nil
    }
}
