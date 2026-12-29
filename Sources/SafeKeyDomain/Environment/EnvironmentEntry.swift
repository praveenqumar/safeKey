public struct EnvironmentEntry: Equatable {
    public let variable: String
    public let value: String

    static let referencePrefix = "safekey://"
    static let variablesThatRedirectACommand: Set<String> = [
        "PATH", "HOME", "SHELL", "USER", "LOGNAME", "BASH_ENV", "ENV", "IFS", "PROMPT_COMMAND", "ZDOTDIR", "XDG_CONFIG_HOME", "CURL_HOME",
        "PYTHONSTARTUP", "PYTHONPATH", "PYTHONHOME", "NODE_PATH", "RUBYOPT", "RUBYLIB", "PERL5OPT", "PERL5LIB",
        "GIT_SSH", "GIT_SSH_COMMAND", "GIT_EXEC_PATH", "GIT_ASKPASS", "SSH_ASKPASS", "AWS_CONFIG_FILE",
        "PAGER", "LESSOPEN", "LESSCLOSE", "EDITOR", "VISUAL",
        "SSL_CERT_FILE", "SSL_CERT_DIR", "CURL_CA_BUNDLE", "REQUESTS_CA_BUNDLE", "NODE_EXTRA_CA_CERTS",
    ]
    static let prefixesThatRedirectACommand = ["DYLD_", "LD_", "GIT_CONFIG", "NPM_CONFIG_"]
    static let suffixesThatRedirectACommand = ["_OPTIONS", "_OPTS"]

    public init(variable: String, value: String) {
        self.variable = variable
        self.value = value
    }

    public static let mostCharactersInAVariableName = 128

    public var hasAValidVariableName: Bool {
        variable.count <= EnvironmentEntry.mostCharactersInAVariableName
            && variable.range(of: "^[A-Za-z_][A-Za-z0-9_]*$", options: .regularExpression) != nil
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
        let upperCased = variable.uppercased()
        return variablesThatRedirectACommand.contains(upperCased)
            || prefixesThatRedirectACommand.contains(where: upperCased.hasPrefix)
            || suffixesThatRedirectACommand.contains(where: upperCased.hasSuffix)
    }

    public var canRedirectTheCommand: Bool { EnvironmentEntry.canRedirectTheCommand(variable: variable) }
}
