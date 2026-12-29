public struct EnvironmentEntry: Equatable {
    public let variable: String
    public let value: String

    static let referencePrefix = "safekey://"

    public init(variable: String, value: String) {
        self.variable = variable
        self.value = value
    }

    public var looksLikeAReference: Bool { value.hasPrefix(EnvironmentEntry.referencePrefix) }

    public var referencedSecret: SecretName? {
        guard looksLikeAReference else { return nil }
        let parts = value.dropFirst(EnvironmentEntry.referencePrefix.count)
            .split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 2 else { return nil }
        return SecretName(service: parts[0], account: parts[1])
    }

    public var canRedirectTheCommand: Bool {
        ["PATH", "BASH_ENV", "ENV"].contains(variable)
            || variable.hasPrefix("DYLD_") || variable.hasPrefix("LD_") || variable.hasSuffix("_OPTIONS")
    }
}
