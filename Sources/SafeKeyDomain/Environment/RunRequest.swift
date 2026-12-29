public struct SecretReference: Equatable {
    public let variable: String
    public let secret: SecretName
}

public enum RunRequestProblem: Equatable {
    case malformedReferences(variables: [String])
    case variablesThatCanRedirectTheCommand([String])
    case variablesSetTwice([String])
    case commandTooLongToShowInFull(characters: Int, limit: Int)
}

public struct RunRequest {
    public let entries: [EnvironmentEntry]
    public let command: [String]

    public static let mostCharactersOfCommandThePanelShows = 400
    static let inheritedVariableKeptThoughItRedirects = "PATH"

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

    public static func argumentForDisplay(_ argument: String) -> String {
        let needsNoQuotes = !argument.isEmpty
            && argument.range(of: "^[A-Za-z0-9_@%+=:,./-]+$", options: .regularExpression) != nil
        return needsNoQuotes ? argument : argument.debugDescription
    }

    public func commandForDisplay(executablePath: String) -> String {
        ([executablePath] + command.dropFirst()).map(RunRequest.argumentForDisplay).joined(separator: " ")
    }

    public var problem: RunRequestProblem? {
        let malformed = entries.filter { $0.looksLikeAReference && $0.referencedSecret == nil }.map(\.variable)
        if !malformed.isEmpty { return .malformedReferences(variables: malformed) }
        guard !references.isEmpty else { return nil }
        let redirecting = entries.filter(\.canRedirectTheCommand).map(\.variable)
        if !redirecting.isEmpty { return .variablesThatCanRedirectTheCommand(redirecting) }
        var seen = Set<String>()
        let setTwice = entries.map(\.variable).filter { !seen.insert($0).inserted }
        if !setTwice.isEmpty { return .variablesSetTwice(setTwice) }
        let shownCharacters = commandForDisplay(executablePath: command[0]).count
        if shownCharacters > RunRequest.mostCharactersOfCommandThePanelShows {
            return .commandTooLongToShowInFull(characters: shownCharacters, limit: RunRequest.mostCharactersOfCommandThePanelShows)
        }
        return nil
    }

    public func inheritedVariablesRemoved(from inherited: [String: String]) -> [String] {
        guard !references.isEmpty else { return [] }
        return inherited.keys.filter {
            EnvironmentEntry.canRedirectTheCommand(variable: $0) && $0 != RunRequest.inheritedVariableKeptThoughItRedirects
        }.sorted()
    }

    public func environment(inherited: [String: String], resolvedWith secrets: [SecretName: String]) -> [String: String] {
        var environment = inherited
        inheritedVariablesRemoved(from: inherited).forEach { environment[$0] = nil }
        for entry in entries {
            environment[entry.variable] = entry.referencedSecret.flatMap { secrets[$0] } ?? entry.value
        }
        return environment
    }
}
