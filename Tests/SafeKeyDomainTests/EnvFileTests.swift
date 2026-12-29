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

@Test func runRequestReplacesOnlyReferencesWithSecrets() {
    let request = RunRequest(envFileText: "A=safekey://sentry/prod\nB=plain\nA2=safekey://sentry/prod", command: ["true"])
    let resolved = request.environment(resolvedWith: [sentryProd: "real-value"])
    #expect(resolved.map(\.value) == ["real-value", "plain", "real-value"])
    #expect(request.referencedSecrets == [sentryProd])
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
    for variable in ["PATH", "DYLD_INSERT_LIBRARIES", "LD_PRELOAD", "NODE_OPTIONS", "BASH_ENV", "ENV"] {
        let request = RunRequest(envFileText: "\(variable)=x\nKEY=safekey://sentry/prod", command: ["true"])
        #expect(request.problem == .variablesThatCanRedirectTheCommand([variable]))
    }
    #expect(RunRequest(envFileText: "PATH=/opt/bin\nPORT=1", command: ["true"]).problem == nil)
    #expect(RunRequest(envFileText: "PATHS=x\nKEY=safekey://sentry/prod", command: ["true"]).problem == nil)
}

@Test func referencesKeepTheVariableThatReceivesEachSecret() {
    let request = RunRequest(envFileText: "A=safekey://sentry/prod\nB=safekey://sentry/prod", command: ["true"])
    #expect(request.references.map(\.variable) == ["A", "B"])
}
