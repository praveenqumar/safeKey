public struct SecretReference: Equatable {
    public let variable: String
    public let secret: SecretName
}

public enum RunRequestProblem: Equatable {
    case invalidVariableNames([String])
    case malformedReferences(variables: [String])
    case variablesThatCanRedirectTheCommand([String])
    case variablesSetTwice([String])
    case searchPathHasARelativeEntry
    case tooManyReferencesToShow(count: Int, limit: Int)
    case commandTooLongToShowInFull(characters: Int, limit: Int)
}

public struct RunRequest {
    public let entries: [EnvironmentEntry]
    public let command: [String]

    public static let mostCharactersOfCommandThePanelShows = 400
    public static let mostReferencesThePanelShows = 8
    public static let mostCharactersOfAPlainValueThePanelShows = 40
    public static let mostCharactersOfAPathThePanelShows = 240
    public static let variablesKeptFromTheCaller: Set<String> = ["PATH", "TERM", "TMPDIR", "LANG", "TZ", "SSH_AUTH_SOCK"]
    public static let variablesTakenFromTheUserRecord = ["HOME", "USER", "LOGNAME", "SHELL"]
    static let prefixKeptFromTheCaller = "LC_"

    public init(envFileText: String, command: [String]) {
        entries = EnvFile.entries(in: envFileText)
        self.command = command
    }

    public var references: [SecretReference] {
        entries.compactMap { entry in entry.referencedSecret.map { SecretReference(variable: entry.variable, secret: $0) } }
    }

    public var referencedSecrets: [SecretName] {
        var seen = Set<SecretName>()
        return references.map(\.secret).filter { seen.insert($0).inserted }
    }

    public static func textForDisplay(_ text: String) -> String {
        let needsNoQuotes = text.range(of: "^[A-Za-z0-9_@%+=:,./-]+$", options: .regularExpression) != nil
        return needsNoQuotes ? text : "\"" + text.unicodeScalars.map { $0.escaped(asASCII: true) }.joined() + "\""
    }

    public static func textForDisplay(_ text: String, atMost limit: Int) -> String {
        textForDisplay(String(text.prefix(limit))) + (text.count > limit ? "…" : "")
    }

    public func commandForDisplay(executablePath: String) -> String {
        ([executablePath] + command.dropFirst()).map(RunRequest.textForDisplay).joined(separator: " ")
    }

    public func problem(executablePath: String, searchPath: String) -> RunRequestProblem? {
        let invalidNames = entries.filter { !$0.hasAValidVariableName }.map(\.variable)
        if !invalidNames.isEmpty { return .invalidVariableNames(invalidNames) }
        let malformed = entries.filter { $0.looksLikeAReference && $0.referencedSecret == nil }.map(\.variable)
        if !malformed.isEmpty { return .malformedReferences(variables: malformed) }
        guard !references.isEmpty else { return nil }
        let redirecting = entries.filter(\.canRedirectTheCommand).map(\.variable)
        if !redirecting.isEmpty { return .variablesThatCanRedirectTheCommand(redirecting) }
        var seen = Set<String>()
        let setTwice = entries.map(\.variable).filter { !seen.insert($0).inserted }
        if !setTwice.isEmpty { return .variablesSetTwice(setTwice) }
        if references.count > RunRequest.mostReferencesThePanelShows {
            return .tooManyReferencesToShow(count: references.count, limit: RunRequest.mostReferencesThePanelShows)
        }
        let everySearchPathEntryIsAbsolute = searchPath.split(separator: ":", omittingEmptySubsequences: false).allSatisfy {
            $0.hasPrefix("/")
        }
        if !everySearchPathEntryIsAbsolute { return .searchPathHasARelativeEntry }
        let shownCharacters = commandForDisplay(executablePath: executablePath).count
        if shownCharacters > RunRequest.mostCharactersOfCommandThePanelShows {
            return .commandTooLongToShowInFull(characters: shownCharacters, limit: RunRequest.mostCharactersOfCommandThePanelShows)
        }
        return nil
    }

    static func isKeptFromTheCaller(_ variable: String) -> Bool {
        variablesKeptFromTheCaller.contains(variable) || variable.hasPrefix(prefixKeptFromTheCaller)
    }

    public func inheritedVariablesRemoved(from inherited: [String: String]) -> [String] {
        guard !references.isEmpty else { return [] }
        return inherited.keys.filter { !RunRequest.isKeptFromTheCaller($0) }.sorted()
    }

    public var plainEntries: [EnvironmentEntry] { entries.filter { $0.referencedSecret == nil } }

    public func environment(
        inherited: [String: String], fromUserRecord userRecord: [String: String], resolvedWith secrets: [SecretName: String]
    ) -> [String: String] {
        var environment = inherited
        if !references.isEmpty {
            environment = inherited.filter { RunRequest.isKeptFromTheCaller($0.key) }
            environment.merge(userRecord) { _, fromUserRecord in fromUserRecord }
        }
        for entry in entries {
            environment[entry.variable] = entry.referencedSecret.flatMap { secrets[$0] } ?? entry.value
        }
        return environment
    }
}
