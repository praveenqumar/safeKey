import SafeKeyDomain
import Testing

let sentryProd = SecretName(service: "sentry", account: "prod")!

@Test func commandParsesEverySubcommand() {
    #expect(Command(arguments: ["list"]) == .list)
    #expect(Command(arguments: ["show", "sentry", "prod"]) == .show(sentryProd))
    #expect(Command(arguments: ["delete", "sentry", "prod"]) == .delete(sentryProd))
    #expect(Command(arguments: ["has", "sentry", "prod"]) == .has(sentryProd))
    #expect(Command(arguments: ["show", "sentry"]) == nil)
    #expect(Command(arguments: ["run", "--", "npm", "start"]) == .run(envFilePath: ".env", command: ["npm", "start"]))
    #expect(Command(arguments: ["run", "--env-file", "a.env", "--", "true"]) == .run(envFilePath: "a.env", command: ["true"]))
    #expect(Command(arguments: ["run", "npm"]) == nil)
    #expect(Command(arguments: ["run", "--"]) == nil)
    #expect(Command(arguments: []) == nil)
}

@Test func storeRequestReadsNamesAndOptions() {
    #expect(StoreRequest(arguments: ["sentry", "prod", "--prefix", "sntrys_"])?.expectedPrefix == "sntrys_")
    #expect(StoreRequest(arguments: ["sentry", "prod"])?.expectedPrefix == nil)
    #expect(StoreRequest(arguments: ["--allow-spaces", "ssh", "passphrase"])?.allowSpaces == true)
    #expect(StoreRequest(arguments: ["sentry", "prod", "--prefix"]) == nil)
    #expect(StoreRequest(arguments: ["sentry"]) == nil)
}

@Test func skillCommandReadsTheNamedAgents() {
    #expect(Command(arguments: ["skill", "show"]) == .skill(.show))
    #expect(Command(arguments: ["skill", "install"]) == .skill(.installForAgentsFoundOnThisMac))
    #expect(Command(arguments: ["skill", "install", "--pi", "--claude"]) == .skill(.install(for: [.claude, .pi])))
    #expect(Command(arguments: ["skill", "install", "--cursor"]) == nil)
    #expect(Command(arguments: ["skill", "install", "--pi", "--pi"]) == nil)
    #expect(Command(arguments: ["skill"]) == nil)
    #expect(Command(arguments: ["skill", "remove"]) == nil)
}

@Test func eachAgentHasItsOwnSkillFile() {
    #expect(Agent.claude.skillFilePathInHome == ".claude/skills/safekey/SKILL.md")
    #expect(Agent.codex.skillFilePathInHome == ".codex/skills/safekey/SKILL.md")
    #expect(Agent.pi.skillFilePathInHome == ".pi/agent/skills/safekey/SKILL.md")
    #expect(Agent.gemini.skillFilePathInHome == ".gemini/skills/safekey/SKILL.md")
}
