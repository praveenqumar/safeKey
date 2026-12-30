import SafeKeyDomain

enum OutputLine {
    static let cancelled = "cancelled"
    static let exists = "exists"
    static let missing = "missing"
    static let noKeysStored = "no keys stored"
    static let commandNotFound = "command not found"
    static let executableChangedAfterApproval = "the executable changed while the panel was open"
    static func removedInheritedVariables(count: Int) -> String {
        let kept = RunRequest.variablesKeptFromTheCaller.sorted().joined(separator: ", ")
        let fromUserRecord = RunRequest.variablesTakenFromTheUserRecord.joined(separator: ", ")
        return "removed \(count) inherited variables. Kept: \(kept), LC_*. From the user record: \(fromUserRecord)"
    }
    static let skillFileMissing = "skill error: this build has no skill file"
    static let noAgentFound = "no agent found in the home folder. Name one: " + Agent.allCases.map(\.option).joined(separator: " ")
    static func skillInstalled(for agent: Agent, at path: String) -> String { "installed \(agent.rawValue) \(path)" }
    static func skillNotInstalled(for agent: Agent, reason: String) -> String { "cannot install for \(agent.rawValue): \(reason)" }
    static let usageLines = [
        "usage: safeKey <service> <account> [--prefix <expected start>] [--allow-spaces]",
        "       safeKey show <service> <account>",
        "       safeKey delete <service> <account>",
        "       safeKey list",
        "       safeKey run [--env-file <path>] -- <command> [arguments]",
        "       safeKey has <service> <account>",
        "       safeKey skill install [--claude] [--codex] [--pi] [--gemini]",
        "       safeKey skill show",
        "       names use letters, digits and . _ @ : / - only, at most 64 characters each",
    ]

    static func runRequestProblem(_ problem: RunRequestProblem) -> String {
        switch problem {
        case .invalidVariableNames(let names):
            let shownNames = names.map { RunRequest.textForDisplay(String($0.prefix(40))) }.joined(separator: ", ")
            return "env file error: a variable name must be letters, digits and _ only, at most "
                + "\(EnvironmentEntry.mostCharactersInAVariableName) characters: \(shownNames)"
        case .malformedReferences(let variables):
            return "env file error: not a valid safekey://service/account reference in \(variables.joined(separator: ", "))"
        case .variablesThatCanRedirectTheCommand(let variables):
            return "env file error: a file with safekey:// references must not set \(variables.joined(separator: ", "))"
        case .variablesSetTwice(let variables):
            return "env file error: a file with safekey:// references must set each variable once: \(variables.joined(separator: ", "))"
        case .tooManyReferencesToShow(let count, let limit):
            return "env file error: the file has \(count) safekey:// references and the panel shows \(limit). Split the file"
        case .searchPathHasARelativeEntry:
            return "environment error: PATH has an empty or relative entry. Use absolute folders only"
        case .commandTooLongToShowInFull(let characters, let limit):
            return "command error: the command has \(characters) characters and the panel shows \(limit). Put it in a script file"
        }
    }

    static func named(_ name: SecretName) -> String { "service=\(name.service) account=\(name.account)" }
    static func stored(_ name: SecretName) -> String { "stored \(named(name))" }
    static func revealed(_ name: SecretName) -> String { "revealed \(named(name))" }
    static func deleted(_ name: SecretName) -> String { "deleted \(named(name))" }
    static func copied(_ name: SecretName, clipboardClearsInSeconds seconds: Int) -> String {
        "copied \(named(name)) clipboard_clears_in_seconds=\(seconds)"
    }
    static func noItem(_ name: SecretName) -> String { "no item for \(named(name))" }
    static func listed(_ name: SecretName) -> String { "\(name.service) \(name.account)" }
    static func storageError(_ error: Any) -> String { "storage error: \(error)" }
    static func touchIDError(code: Int, description: String) -> String { "touch id: \(code) \(description)" }
    static func cannotReadEnvFile(_ path: String) -> String { "cannot read env file: \(path)" }
    static func cannotRun(_ command: String, reason: String) -> String { "cannot run \(command): \(reason)" }
}
