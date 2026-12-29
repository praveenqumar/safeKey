import Foundation
import SafeKeyDomain

func variablesFromTheUserRecord() -> [String: String] {
    guard let record = getpwuid(getuid())?.pointee else {
        return ["HOME": NSHomeDirectory(), "USER": NSUserName(), "LOGNAME": NSUserName()]
    }
    let name = String(cString: record.pw_name)
    return ["HOME": String(cString: record.pw_dir), "USER": name, "LOGNAME": name, "SHELL": String(cString: record.pw_shell)]
}

func writeToStandardError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

func replaceThisProcess(with run: RunAwaitingApproval, secrets: [SecretName: String]) -> Never {
    guard run.executable.isUnchangedOnDisk else {
        writeToStandardError(OutputLine.cannotRun(run.executable.path, reason: OutputLine.executableChangedAfterApproval))
        exit(126)
    }
    let inherited = ProcessInfo.processInfo.environment
    let removed = run.request.inheritedVariablesRemoved(from: inherited)
    if !removed.isEmpty { writeToStandardError(OutputLine.removedInheritedVariables(count: removed.count)) }
    let environment = run.request.environment(inherited: inherited, fromUserRecord: variablesFromTheUserRecord(), resolvedWith: secrets)
    var argumentsForExec = run.request.command.map { strdup($0) }
    argumentsForExec.append(nil)
    var environmentForExec = environment.map { strdup("\($0.key)=\($0.value)") }
    environmentForExec.append(nil)
    execve(run.executable.path, argumentsForExec, environmentForExec)
    writeToStandardError(OutputLine.cannotRun(run.executable.path, reason: String(cString: strerror(errno))))
    exit(127)
}
