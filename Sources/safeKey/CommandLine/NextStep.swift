import Foundation
import SafeKeyDomain
import SafeKeySecurity

enum PanelNeeded {
    case store(StoreRequest)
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

func nextStepForRun(envFilePath: String, command: [String], in vault: Vault) -> NextStep {
    guard let envFileText = try? String(contentsOfFile: envFilePath, encoding: .utf8) else {
        return .exit(code: 2, standardError: [OutputLine.cannotReadEnvFile(envFilePath)])
    }
    let request = RunRequest(envFileText: envFileText, command: command)
    if let problem = request.problem {
        return .exit(code: 2, standardError: [OutputLine.runRequestProblem(problem)])
    }
    let missingSecrets = request.referencedSecrets.filter { !vault.contains($0) }
    guard missingSecrets.isEmpty else {
        return .exit(code: 1, standardError: missingSecrets.map(OutputLine.noItem))
    }
    let searchPath = ProcessInfo.processInfo.environment["PATH"] ?? ""
    guard let executable = ExecutableFile(forCommand: command[0], searchPath: searchPath) else {
        return .exit(code: 127, standardError: [OutputLine.cannotRun(command[0], reason: OutputLine.commandNotFound)])
    }
    let run = RunAwaitingApproval(
        request: request,
        executable: executable,
        envFilePath: URL(fileURLWithPath: envFilePath).resolvingSymlinksInPath().path
    )
    return request.referencedSecrets.isEmpty ? .exec(run) : .present(.run(run))
}

func nextStep(for command: Command, in vault: Vault) -> NextStep {
    switch command {
    case .store(let request):
        return .present(.store(request))
    case .show(let name):
        return vault.contains(name) ? .present(.reveal(name)) : .exit(code: 1, standardError: [OutputLine.noItem(name)])
    case .delete(let name):
        return vault.contains(name) ? .present(.delete(name)) : .exit(code: 1, standardError: [OutputLine.noItem(name)])
    case .has(let name):
        return vault.contains(name)
            ? .exit(code: 0, standardOutput: [OutputLine.exists])
            : .exit(code: 1, standardOutput: [OutputLine.missing])
    case .list:
        guard let vaultIsEmpty = try? vault.isEmpty() else {
            return .exit(code: 2, standardError: [OutputLine.storageError(VaultError.fileUnreadable("items"))])
        }
        return vaultIsEmpty ? .exit(code: 0, standardError: [OutputLine.noKeysStored]) : .present(.list)
    case .run(let envFilePath, let command):
        return nextStepForRun(envFilePath: envFilePath, command: command, in: vault)
    }
}
