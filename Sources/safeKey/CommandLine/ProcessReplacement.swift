import Foundation
import SafeKeyDomain

func writeToStandardError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

func replaceThisProcess(with run: ApprovedRun, secrets: [SecretName: String]) -> Never {
    for entry in run.request.environment(resolvedWith: secrets) {
        setenv(entry.variable, entry.value, 1)
    }
    var commandForExec = run.request.command.map { strdup($0) }
    commandForExec.append(nil)
    execv(run.executablePath, commandForExec)
    writeToStandardError(OutputLine.cannotRun(run.executablePath, reason: String(cString: strerror(errno))))
    exit(127)
}
