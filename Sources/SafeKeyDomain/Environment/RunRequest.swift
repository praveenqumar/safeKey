public struct SecretReference: Equatable {
    public let variable: String
    public let secret: SecretName
}

public enum RunRequestProblem: Equatable {
    case malformedReferences(variables: [String])
    case variablesThatCanRedirectTheCommand([String])
}

public struct RunRequest {
    public let entries: [EnvironmentEntry]
    public let command: [String]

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

    public var problem: RunRequestProblem? {
        let malformed = entries.filter { $0.looksLikeAReference && $0.referencedSecret == nil }.map(\.variable)
        if !malformed.isEmpty { return .malformedReferences(variables: malformed) }
        let redirecting = entries.filter(\.canRedirectTheCommand).map(\.variable)
        if !references.isEmpty, !redirecting.isEmpty { return .variablesThatCanRedirectTheCommand(redirecting) }
        return nil
    }

    public func environment(resolvedWith secrets: [SecretName: String]) -> [EnvironmentEntry] {
        entries.map { entry in
            EnvironmentEntry(variable: entry.variable, value: entry.referencedSecret.flatMap { secrets[$0] } ?? entry.value)
        }
    }
}
