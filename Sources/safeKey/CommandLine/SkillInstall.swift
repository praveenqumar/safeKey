import Foundation
import SafeKeyDomain

func skillTextShippedWithThisApp() -> String? {
    guard let executable = Bundle.main.executableURL?.resolvingSymlinksInPath() else { return nil }
    let skillFile = executable.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/SKILL.md")
    return try? String(contentsOf: skillFile, encoding: .utf8)
}

func agentsFound(inHome home: URL) -> [Agent] {
    Agent.allCases.filter { FileManager.default.fileExists(atPath: home.appendingPathComponent($0.homeFolderName).path) }
}

func nextStepForSkill(_ skill: SkillCommand, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> NextStep {
    guard let skillText = skillTextShippedWithThisApp() else { return .exit(code: 2, standardError: [OutputLine.skillFileMissing]) }
    let agents: [Agent]
    switch skill {
    case .show:
        return .exit(code: 0, standardOutput: [skillText.trimmingCharacters(in: .newlines)])
    case .installForAgentsFoundOnThisMac:
        agents = agentsFound(inHome: home)
    case .install(let namedAgents):
        agents = namedAgents
    }
    guard !agents.isEmpty else { return .exit(code: 1, standardError: [OutputLine.noAgentFound]) }
    var installed: [String] = []
    var failed: [String] = []
    for agent in agents {
        let skillFile = home.appendingPathComponent(agent.skillFilePathInHome)
        do {
            try FileManager.default.createDirectory(at: skillFile.deletingLastPathComponent(), withIntermediateDirectories: true)
            try skillText.write(to: skillFile, atomically: true, encoding: .utf8)
            installed.append(OutputLine.skillInstalled(for: agent, at: skillFile.path))
        } catch {
            failed.append(OutputLine.skillNotInstalled(for: agent, reason: error.localizedDescription))
        }
    }
    return .exit(code: failed.isEmpty ? 0 : 2, standardOutput: installed, standardError: failed)
}
