import SafeKeyDomain
import Testing

@Test func envFileKeepsPlainValuesAndFindsReferences() {
    let request = RunRequest(
        envFileText: "# note\nexport A=safekey://sentry/prod\nB = \"two words\"\nC=safekey://bad name/x\n\nD=a=b\nE=safekey://aws/team/prod",
        command: ["true"]
    )
    #expect(request.entries.map(\.variable) == ["A", "B", "C", "D", "E"])
    #expect(request.entries[1].value == "two words")
    #expect(request.entries[2].referencedSecret == nil)
    #expect(request.entries[2].looksLikeAReference)
    #expect(request.entries[3].value == "a=b")
    #expect(request.referencedSecrets == [sentryProd, SecretName(service: "aws", account: "team/prod")!])
}

@Test func environmentReplacesReferencesAndDropsInheritedRedirectingVariables() {
    let request = RunRequest(envFileText: "A=safekey://sentry/prod\nB=plain", command: ["true"])
    let inherited = ["HOME": "/h", "PATH": "/bin", "NODE_OPTIONS": "--require x", "DYLD_INSERT_LIBRARIES": "x", "PYTHONSTARTUP": "x", "B": "old"]
    #expect(request.inheritedVariablesRemoved(from: inherited) == ["DYLD_INSERT_LIBRARIES", "NODE_OPTIONS", "PYTHONSTARTUP"])
    #expect(request.environment(inherited: inherited, resolvedWith: [sentryProd: "real"]) == ["HOME": "/h", "PATH": "/bin", "A": "real", "B": "plain"])
}

@Test func environmentWithoutReferencesKeepsEveryInheritedVariable() {
    let request = RunRequest(envFileText: "PORT=1", command: ["true"])
    let inherited = ["NODE_OPTIONS": "--require x"]
    #expect(request.inheritedVariablesRemoved(from: inherited).isEmpty)
    #expect(request.environment(inherited: inherited, resolvedWith: [:]) == ["NODE_OPTIONS": "--require x", "PORT": "1"])
}

@Test func commandDisplayKeepsArgumentBoundariesAndControlCharactersVisible() {
    #expect(RunRequest.argumentForDisplay("npm") == "npm")
    #expect(RunRequest.argumentForDisplay("a b") == "\"a b\"")
    #expect(RunRequest.argumentForDisplay("") == "\"\"")
    #expect(RunRequest.argumentForDisplay("x\n\ny") == "\"x\\n\\ny\"")
    let twoArguments = RunRequest(envFileText: "", command: ["sh", "-c", "a", "b"]).commandForDisplay(executablePath: "/bin/sh")
    let oneArgument = RunRequest(envFileText: "", command: ["sh", "-c", "a b"]).commandForDisplay(executablePath: "/bin/sh")
    #expect(twoArguments != oneArgument)
}

@Test func referencesNeedEachVariableOnceAndACommandThatFitsThePanel() {
    #expect(RunRequest(envFileText: "A=safekey://sentry/prod\nA=other", command: ["true"]).problem == .variablesSetTwice(["A"]))
    let longArgument = String(repeating: "x", count: 500)
    #expect(RunRequest(envFileText: "A=safekey://sentry/prod", command: ["sh", "-c", longArgument]).problem
        == .commandTooLongToShowInFull(characters: 506, limit: 400))
    #expect(RunRequest(envFileText: "PORT=1", command: ["sh", "-c", longArgument]).problem == nil)
}

@Test func envFileEdgeCases() {
    let entries = EnvFile.entries(in: "EMPTY=\nUNMATCHED=\"half\nSPACED = a b \n=novariable\nNOEQUALS\nHASH=a#b")
    #expect(entries.map(\.variable) == ["EMPTY", "UNMATCHED", "SPACED", "HASH"])
    #expect(entries.map(\.value) == ["", "\"half", "a b", "a#b"])
}

@Test func malformedReferenceIsAProblemAndNotAPlainValue() {
    let request = RunRequest(envFileText: "GOOD=safekey://sentry/prod\nBAD=safekey://bad name/x\nWORSE=safekey://nopart", command: ["true"])
    #expect(request.problem == .malformedReferences(variables: ["BAD", "WORSE"]))
}

@Test func referencesMustNotComeWithVariablesThatRedirectTheCommand() {
    for variable in ["PATH", "DYLD_INSERT_LIBRARIES", "LD_PRELOAD", "NODE_OPTIONS", "BASH_ENV", "ENV", "PYTHONSTARTUP", "RUBYOPT", "GIT_SSH_COMMAND", "SSL_CERT_FILE"] {
        let request = RunRequest(envFileText: "\(variable)=x\nKEY=safekey://sentry/prod", command: ["true"])
        #expect(EnvironmentEntry.canRedirectTheCommand(variable: variable))
        #expect(request.problem == .variablesThatCanRedirectTheCommand([variable]))
    }
    #expect(RunRequest(envFileText: "PATH=/opt/bin\nPORT=1", command: ["true"]).problem == nil)
    #expect(RunRequest(envFileText: "PATHS=x\nKEY=safekey://sentry/prod", command: ["true"]).problem == nil)
}

@Test func referencesKeepTheVariableThatReceivesEachSecret() {
    let request = RunRequest(envFileText: "A=safekey://sentry/prod\nB=safekey://sentry/prod", command: ["true"])
    #expect(request.references.map(\.variable) == ["A", "B"])
}
