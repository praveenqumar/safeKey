import Foundation
import SafeKeyDomain
import SafeKeySecurity

enum PanelNeeded {
    case store(StoreRequest, replacesExistingValue: Bool)
    case reveal(SecretName)
    case delete(SecretName)
    case list
    case run(RunAwaitingApproval)
}

struct RunAwaitingApproval {
    let request: RunRequest
    let executable: ExecutableFile
    let envFilePath: String
}

enum NextStep {
    case present(PanelNeeded)
    case exit(code: Int32, standardOutput: [String] = [], standardError: [String] = [])
    case exec(RunAwaitingApproval)
}

func nextStepForRun(envFilePath: String, command: [String], in vault: Vault) throws -> NextStep {
    guard let envFileText = try? String(contentsOfFile: envFilePath, encoding: .utf8) else {
        return .exit(code: 2, standardError: [OutputLine.cannotReadEnvFile(envFilePath)])
    }
    let request = RunRequest(envFileText: envFileText, command: command)
    let searchPath = ProcessInfo.processInfo.environment["PATH"] ?? ""
    guard let executable = ExecutableFile(forCommand: command[0], searchPath: searchPath) else {
        return .exit(code: 127, standardError: [OutputLine.cannotRun(command[0], reason: OutputLine.commandNotFound)])
    }
    if let problem = request.problem(executablePath: executable.path, searchPath: searchPath) {
        return .exit(code: 2, standardError: [OutputLine.runRequestProblem(problem)])
    }
    let missingSecrets = try request.referencedSecrets.filter { try !vault.contains($0) }
    guard missingSecrets.isEmpty else {
        return .exit(code: 1, standardError: missingSecrets.map(OutputLine.noItem))
    }
    let run = RunAwaitingApproval(
        request: request,
        executable: executable,
        envFilePath: URL(fileURLWithPath: envFilePath).resolvingSymlinksInPath().path
    )
    return request.referencedSecrets.isEmpty ? .exec(run) : .present(.run(run))
}

func nextStep(for command: Command, in vault: Vault) throws -> NextStep {
    switch command {
    case .store(let request):
        return .present(.store(request, replacesExistingValue: try vault.contains(request.name)))
    case .show(let name):
        return try vault.contains(name) ? .present(.reveal(name)) : .exit(code: 1, standardError: [OutputLine.noItem(name)])
    case .delete(let name):
        return try vault.contains(name) ? .present(.delete(name)) : .exit(code: 1, standardError: [OutputLine.noItem(name)])
    case .has(let name):
        return try vault.contains(name)
            ? .exit(code: 0, standardOutput: [OutputLine.exists])
            : .exit(code: 1, standardOutput: [OutputLine.missing])
    case .list:
        return try vault.isEmpty() ? .exit(code: 0, standardError: [OutputLine.noKeysStored]) : .present(.list)
    case .run(let envFilePath, let command):
        return try nextStepForRun(envFilePath: envFilePath, command: command, in: vault)
    case .skill(let skill):
        return nextStepForSkill(skill)
    }
}

func nextStepOrStorageError(for command: Command, in vault: Vault) -> NextStep {
    do {
        return try nextStep(for: command, in: vault)
    } catch {
        return .exit(code: 2, standardError: [OutputLine.storageError(error)])
    }
}
