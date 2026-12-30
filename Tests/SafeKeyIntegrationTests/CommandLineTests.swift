import Foundation
import Testing

let nameThatIsNeverStored = ["integration-test-\(UUID().uuidString)", "none"]

@Test func badArgumentsPrintUsageAndExitWith2() throws {
    for arguments in [[], ["only-one-name"], ["two words", "prod"], ["show", "sentry"], ["run", "true"]] {
        let result = try BuiltBinary.run(arguments)
        #expect(result.exitCode == 2)
        #expect(result.standardError.hasPrefix("usage: safeKey"))
        #expect(result.standardOutput.isEmpty)
    }
}

@Test func hasReportsMissingWithExit1() throws {
    let result = try BuiltBinary.run(["has"] + nameThatIsNeverStored)
    #expect(result.standardOutput == "missing\n")
    #expect(result.exitCode == 1)
}

@Test func showAndDeleteOfAMissingItemStopBeforeAnyPanel() throws {
    for subcommand in ["show", "delete"] {
        let result = try BuiltBinary.run([subcommand] + nameThatIsNeverStored)
        #expect(result.exitCode == 1)
        #expect(result.standardError.hasPrefix("no item for service="))
    }
}

@Test func runWithoutReferencesStartsTheCommandWithTheEnvFileValues() throws {
    let envFile = try BuiltBinary.temporaryEnvFile("PLAIN=\"hello world\"\nexport PORT=3000\n")
    let result = try BuiltBinary.run(["run", "--env-file", envFile, "--", "sh", "-c", "echo \"$PLAIN:$PORT\"; exit 7"])
    #expect(result.standardOutput == "hello world:3000\n")
    #expect(result.exitCode == 7)
}

@Test func runWithAMissingReferenceStopsBeforeTheCommand() throws {
    let envFile = try BuiltBinary.temporaryEnvFile("KEY=safekey://\(nameThatIsNeverStored.joined(separator: "/"))\n")
    let result = try BuiltBinary.run(["run", "--env-file", envFile, "--", "sh", "-c", "echo started"])
    #expect(result.exitCode == 1)
    #expect(result.standardOutput.isEmpty)
    #expect(result.standardError.hasPrefix("no item for service="))
}

@Test func runReportsAnUnreadableEnvFileAndAnUnknownCommand() throws {
    #expect(try BuiltBinary.run(["run", "--env-file", "/nonexistent.env", "--", "true"]).exitCode == 2)
    let envFile = try BuiltBinary.temporaryEnvFile("A=1\n")
    #expect(try BuiltBinary.run(["run", "--env-file", envFile, "--", "no-such-command-xyz"]).exitCode == 127)
}

@Test func runRefusesAMalformedReferenceAndARedirectingVariable() throws {
    let malformed = try BuiltBinary.temporaryEnvFile("KEY=safekey://bad name/x\n")
    let redirecting = try BuiltBinary.temporaryEnvFile("PATH=/tmp/evil\nKEY=safekey://sentry/prod\n")
    let invalidName = try BuiltBinary.temporaryEnvFile("KEY ← sentry / dev=safekey://sentry/prod\n")
    for envFile in [malformed, redirecting, invalidName] {
        let result = try BuiltBinary.run(["run", "--env-file", envFile, "--", "sh", "-c", "echo started"])
        #expect(result.exitCode == 2)
        #expect(result.standardOutput.isEmpty)
        #expect(result.standardError.hasPrefix("env file error:"))
    }
}

@Test func runRefusesADirectoryAsTheCommand() throws {
    let envFile = try BuiltBinary.temporaryEnvFile("A=1\n")
    #expect(try BuiltBinary.run(["run", "--env-file", envFile, "--", "/usr/bin"]).exitCode == 127)
}

@Test func skillShowPrintsTheSkillAndABadAgentPrintsUsage() throws {
    let shown = try BuiltBinary.run(["skill", "show"])
    #expect(shown.exitCode == 0)
    #expect(shown.standardOutput.hasPrefix("---\nname: safekey"))
    let badAgent = try BuiltBinary.run(["skill", "install", "--cursor"])
    #expect(badAgent.exitCode == 2)
    #expect(badAgent.standardError.hasPrefix("usage: "))
}
