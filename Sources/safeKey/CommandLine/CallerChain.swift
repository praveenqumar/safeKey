import Foundation
import SafeKeyDomain

enum CallerChain {
    static func parentProcess(of processID: Int32) -> (parentID: Int32, name: String)? {
        let processStatus = Process()
        processStatus.executableURL = URL(fileURLWithPath: "/bin/ps")
        processStatus.arguments = ["-o", "ppid=,comm=", "-p", String(processID)]
        let output = Pipe()
        processStatus.standardOutput = output
        guard (try? processStatus.run()) != nil else { return nil }
        let line = String(data: output.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        processStatus.waitUntilExit()
        let fields = line.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " ", maxSplits: 1)
        guard fields.count == 2, let parentID = Int32(fields[0]) else { return nil }
        let name = URL(fileURLWithPath: String(fields[1])).lastPathComponent
        return (parentID, name.hasPrefix("-") ? String(name.dropFirst()) : name)
    }

    static func observed() -> String {
        var callerNames: [String] = []
        var processID = getppid()
        while processID > 1, callerNames.count < 4, let caller = parentProcess(of: processID) {
            if caller.name == "login" { break }
            callerNames.append(RunRequest.textForDisplay(caller.name, atMost: RunRequest.mostCharactersOfAPlainValueThePanelShows))
            processID = caller.parentID
        }
        return callerNames.isEmpty ? "unknown caller" : callerNames.joined(separator: " ← ")
    }
}
