public struct EnvironmentEntry: Equatable {
    public let variable: String
    public let value: String

    static let referencePrefix = "safekey://"
    static let variablesThatRedirectACommand: Set<String> = [
        "PATH", "BASH_ENV", "ENV", "IFS", "PROMPT_COMMAND", "ZDOTDIR",
        "PYTHONSTARTUP", "PYTHONPATH", "PYTHONHOME", "NODE_PATH", "RUBYOPT", "RUBYLIB", "PERL5OPT", "PERL5LIB",
        "GIT_SSH", "GIT_SSH_COMMAND", "GIT_EXEC_PATH",
        "SSL_CERT_FILE", "SSL_CERT_DIR", "CURL_CA_BUNDLE", "REQUESTS_CA_BUNDLE", "NODE_EXTRA_CA_CERTS",
    ]
    static let prefixesThatRedirectACommand = ["DYLD_", "LD_"]
    static let suffixThatRedirectsACommand = "_OPTIONS"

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

    public static func canRedirectTheCommand(variable: String) -> Bool {
        variablesThatRedirectACommand.contains(variable)
            || prefixesThatRedirectACommand.contains(where: variable.hasPrefix)
            || variable.hasSuffix(suffixThatRedirectsACommand)
    }

    public var canRedirectTheCommand: Bool { EnvironmentEntry.canRedirectTheCommand(variable: variable) }
}
