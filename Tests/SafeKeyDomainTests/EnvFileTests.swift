import SafeKeyDomain
import Testing

@Test func envFileKeepsPlainValuesAndFindsReferences() {
    let request = RunRequest(
        envFileText:
            "# note\nexport A=safekey://sentry/prod\nB = \"two words\"\nC=safekey://bad name/x\n\nD=a=b\nE=safekey://aws/team/prod",
        command: ["true"]
    )
    #expect(request.entries.map(\.variable) == ["A", "B", "C", "D", "E"])
    #expect(request.entries[1].value == "two words")
    #expect(request.entries[2].referencedSecret == nil)
    #expect(request.entries[2].looksLikeAReference)
    #expect(request.entries[3].value == "a=b")
    #expect(request.referencedSecrets == [sentryProd, SecretName(service: "aws", account: "team/prod")!])
}

func problem(in request: RunRequest, executablePath: String = "/usr/bin/true", searchPath: String = "/usr/bin:/bin") -> RunRequestProblem? {
    request.problem(executablePath: executablePath, searchPath: searchPath)
}

@Test func withReferencesOnlyAnAllowlistOfInheritedVariablesReachesTheCommand() {
    let request = RunRequest(envFileText: "A=safekey://sentry/prod\nB=plain", command: ["true"])
    let inherited = [
        "HOME": "/attacker", "PATH": "/bin", "LC_ALL": "C", "NODE_OPTIONS": "x", "npm_config_node_options": "x",
        "GIT_CONFIG_COUNT": "1", "AWS_PROFILE": "p", "B": "old", "SHELL": "/attacker/sh",
    ]
    #expect(
        request.inheritedVariablesRemoved(from: inherited) == [
            "AWS_PROFILE", "B", "GIT_CONFIG_COUNT", "HOME", "NODE_OPTIONS", "SHELL", "npm_config_node_options",
        ])
    #expect(
        request.environment(
            inherited: inherited, fromUserRecord: ["HOME": "/Users/real", "SHELL": "/bin/zsh"], resolvedWith: [sentryProd: "real"])
            == ["HOME": "/Users/real", "SHELL": "/bin/zsh", "PATH": "/bin", "LC_ALL": "C", "A": "real", "B": "plain"])
}

@Test func withoutReferencesEveryInheritedVariableIsKept() {
    let request = RunRequest(envFileText: "PORT=1", command: ["true"])
    let inherited = ["NODE_OPTIONS": "--require x", "HOME": "/h"]
    #expect(request.inheritedVariablesRemoved(from: inherited).isEmpty)
    #expect(
        request.environment(inherited: inherited, fromUserRecord: ["HOME": "/Users/real"], resolvedWith: [:])
            == ["NODE_OPTIONS": "--require x", "HOME": "/h", "PORT": "1"])
}

@Test func commandDisplayKeepsArgumentBoundariesAndEveryNonPrintableCharacterVisible() {
    #expect(RunRequest.textForDisplay("npm") == "npm")
    #expect(RunRequest.textForDisplay("a b") == "\"a b\"")
    #expect(RunRequest.textForDisplay("") == "\"\"")
    #expect(RunRequest.textForDisplay("x\n\ny") == "\"x\\n\\ny\"")
    for scalar in ["\u{2028}", "\u{2029}", "\u{85}", "\u{202E}", "\u{200B}", "\u{3000}"] {
        let shown = RunRequest.textForDisplay("a\(scalar)b")
        #expect(shown.unicodeScalars.allSatisfy { $0.isASCII && $0.value >= 0x20 && $0.value < 0x7F })
        #expect(shown.contains("\\u{"))
    }
    let twoArguments = RunRequest(envFileText: "", command: ["sh", "-c", "a", "b"]).commandForDisplay(executablePath: "/bin/sh")
    let oneArgument = RunRequest(envFileText: "", command: ["sh", "-c", "a b"]).commandForDisplay(executablePath: "/bin/sh")
    #expect(twoArguments != oneArgument)
}

@Test func referencesNeedEachVariableOnceAnAbsoluteSearchPathAndACommandThatFitsThePanel() {
    #expect(problem(in: RunRequest(envFileText: "A=safekey://sentry/prod\nA=other", command: ["true"])) == .variablesSetTwice(["A"]))
    let withReference = RunRequest(envFileText: "A=safekey://sentry/prod", command: ["sh", "-c", String(repeating: "x", count: 500)])
    #expect(problem(in: withReference, executablePath: "/bin/sh") == .commandTooLongToShowInFull(characters: 511, limit: 400))
    let separators = RunRequest(envFileText: "A=safekey://sentry/prod", command: ["sh", "-c", String(repeating: "\u{2028}", count: 390)])
    #expect(problem(in: separators, executablePath: "/bin/sh") != nil)
    for searchPath in ["/bin:.", "/bin::/usr/bin", "bin", ""] {
        #expect(
            problem(in: RunRequest(envFileText: "A=safekey://sentry/prod", command: ["true"]), searchPath: searchPath)
                == .searchPathHasARelativeEntry)
    }
    #expect(
        problem(in: RunRequest(envFileText: "PORT=1", command: ["sh", "-c", String(repeating: "x", count: 500)]), searchPath: ".") == nil)
}

@Test func envFileEdgeCases() {
    let entries = EnvFile.entries(in: "EMPTY=\nUNMATCHED=\"half\nSPACED = a b \n=novariable\nNOEQUALS\nHASH=a#b")
    #expect(entries.map(\.variable) == ["EMPTY", "UNMATCHED", "SPACED", "HASH"])
    #expect(entries.map(\.value) == ["", "\"half", "a b", "a#b"])
}

@Test func malformedReferenceIsAProblemAndNotAPlainValue() {
    let request = RunRequest(envFileText: "GOOD=safekey://sentry/prod\nBAD=safekey://bad name/x\nWORSE=safekey://nopart", command: ["true"])
    #expect(problem(in: request) == .malformedReferences(variables: ["BAD", "WORSE"]))
}

@Test func referencesMustNotComeWithVariablesThatRedirectTheCommand() {
    for variable in [
        "PATH", "DYLD_INSERT_LIBRARIES", "LD_PRELOAD", "NODE_OPTIONS", "BASH_ENV", "ENV", "PYTHONSTARTUP", "RUBYOPT", "GIT_SSH_COMMAND",
        "SSL_CERT_FILE",
        "npm_config_node_options", "GIT_CONFIG_COUNT", "GIT_CONFIG_GLOBAL", "HOME", "XDG_CONFIG_HOME", "AWS_CONFIG_FILE", "PAGER",
        "LESSOPEN", "GIT_ASKPASS", "JAVA_OPTS", "MAVEN_OPTS", "SHELL", "USER", "LOGNAME",
    ] {
        let request = RunRequest(envFileText: "\(variable)=x\nKEY=safekey://sentry/prod", command: ["true"])
        #expect(EnvironmentEntry.canRedirectTheCommand(variable: variable))
        #expect(problem(in: request) == .variablesThatCanRedirectTheCommand([variable]))
    }
    #expect(problem(in: RunRequest(envFileText: "PATH=/opt/bin\nPORT=1", command: ["true"])) == nil)
    #expect(problem(in: RunRequest(envFileText: "PATHS=x\nKEY=safekey://sentry/prod", command: ["true"])) == nil)
}

@Test func referencesKeepTheVariableThatReceivesEachSecret() {
    let request = RunRequest(envFileText: "A=safekey://sentry/prod\nB=safekey://sentry/prod", command: ["true"])
    #expect(request.references.map(\.variable) == ["A", "B"])
}

@Test func moreReferencesThanThePanelShowsAreRefused() {
    let nineReferences = (1...9).map { "K\($0)=safekey://sentry/prod" }.joined(separator: "\n")
    #expect(problem(in: RunRequest(envFileText: nineReferences, command: ["true"])) == .tooManyReferencesToShow(count: 9, limit: 8))
    let request = RunRequest(envFileText: "PORT=1\nK=safekey://sentry/prod\nHOST=h", command: ["true"])
    #expect(request.plainEntries.map(\.variable) == ["PORT", "HOST"])
}

@Test func variableNamesAreLettersDigitsAndUnderscoreWithALengthLimit() {
    let spaced = "A" + String(repeating: " ", count: 3000) + "B"
    for name in [spaced, "KEY ← sentry / dev", "A\u{202E}B", "1A", "A-B", String(repeating: "A", count: 129)] {
        let request = RunRequest(envFileText: "\(name)=safekey://sentry/prod", command: ["true"])
        #expect(problem(in: request) == .invalidVariableNames([name]))
    }
    #expect(problem(in: RunRequest(envFileText: "bad name=1", command: ["true"])) == .invalidVariableNames(["bad name"]))
    #expect(problem(in: RunRequest(envFileText: "_Ok_1=safekey://sentry/prod", command: ["true"])) == nil)
}

@Test func textFromTheCallerIsShownEscapedAndCutAtALimit() {
    #expect(RunRequest.textForDisplay("/tmp/a.env", atMost: 40) == "/tmp/a.env")
    #expect(RunRequest.textForDisplay(String(repeating: "a", count: 50), atMost: 40) == String(repeating: "a", count: 40) + "…")
    for text in ["/tmp/a\nb.env", "zsh\u{202E}evil", "sk_ paste your root key here"] {
        let shown = RunRequest.textForDisplay(text, atMost: 40)
        #expect(shown.hasPrefix("\"") && shown.hasSuffix("\""))
        #expect(shown.unicodeScalars.allSatisfy { $0.isASCII && $0.value >= 0x20 && $0.value < 0x7F })
    }
    let cutAndEscaped = RunRequest.textForDisplay(String(repeating: "\u{2028}", count: 500), atMost: 40)
    #expect(cutAndEscaped.hasSuffix("\"…"))
    #expect(cutAndEscaped.count == 40 * "\\u{2028}".count + 3)
}
