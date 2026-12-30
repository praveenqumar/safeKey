public enum Agent: String, CaseIterable, Equatable {
    case claude
    case codex
    case pi
    case gemini

    public var homeFolderName: String {
        "." + rawValue
    }

    public var skillFilePathInHome: String {
        let skillsFolder = self == .pi ? ".pi/agent/skills" : homeFolderName + "/skills"
        return skillsFolder + "/safekey/SKILL.md"
    }

    public var option: String {
        "--" + rawValue
    }
}

public enum SkillCommand: Equatable {
    case show
    case installForAgentsFoundOnThisMac
    case install(for: [Agent])

    public init?(arguments: [String]) {
        switch arguments.first {
        case "show" where arguments.count == 1:
            self = .show
        case "install" where arguments.count == 1:
            self = .installForAgentsFoundOnThisMac
        case "install":
            let options = arguments.dropFirst()
            let namedAgents = Agent.allCases.filter { options.contains($0.option) }
            guard Set(options).count == options.count, namedAgents.count == options.count else { return nil }
            self = .install(for: namedAgents)
        default:
            return nil
        }
    }
}
