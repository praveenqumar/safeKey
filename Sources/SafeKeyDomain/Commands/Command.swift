public enum Command: Equatable {
    case store(StoreRequest)
    case show(SecretName)
    case delete(SecretName)
    case has(SecretName)
    case list
    case run(envFilePath: String, command: [String])
    case skill(SkillCommand)

    public init?(arguments: [String]) {
        let afterSubcommand = Array(arguments.dropFirst())
        func nameAfterSubcommand() -> SecretName? {
            afterSubcommand.count == 2 ? SecretName(service: afterSubcommand[0], account: afterSubcommand[1]) : nil
        }
        switch arguments.first {
        case "list" where arguments.count == 1:
            self = .list
        case "show":
            guard let name = nameAfterSubcommand() else { return nil }
            self = .show(name)
        case "delete":
            guard let name = nameAfterSubcommand() else { return nil }
            self = .delete(name)
        case "has":
            guard let name = nameAfterSubcommand() else { return nil }
            self = .has(name)
        case "run":
            guard let run = Command.parseRun(afterSubcommand) else { return nil }
            self = run
        case "skill":
            guard let skill = SkillCommand(arguments: afterSubcommand) else { return nil }
            self = .skill(skill)
        default:
            guard let request = StoreRequest(arguments: arguments) else { return nil }
            self = .store(request)
        }
    }

    static func parseRun(_ arguments: [String]) -> Command? {
        guard let separator = arguments.firstIndex(of: "--") else { return nil }
        let command = Array(arguments[(separator + 1)...])
        let options = Array(arguments[..<separator])
        guard !command.isEmpty else { return nil }
        if options.isEmpty { return .run(envFilePath: ".env", command: command) }
        guard options.count == 2, options[0] == "--env-file" else { return nil }
        return .run(envFilePath: options[1], command: command)
    }
}
