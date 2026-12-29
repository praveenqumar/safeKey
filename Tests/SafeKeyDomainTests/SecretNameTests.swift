import SafeKeyDomain
import Testing

@Test func secretNameAcceptsOnlySafeCharacters() {
    #expect(SecretName(service: "sentry-auth_token@prod", account: "team/prod") != nil)
    #expect(SecretName(service: "two words", account: "prod") == nil)
    #expect(SecretName(service: "-A", account: "prod") == nil)
    #expect(SecretName(service: "line\nbreak", account: "prod") == nil)
    #expect(SecretName(service: String(repeating: "a", count: 64), account: "prod") != nil)
    #expect(SecretName(service: String(repeating: "a", count: 65), account: "prod") == nil)
    #expect(SecretName(service: "sentry", account: String(repeating: "a", count: 65)) == nil)
}

@Test func pasteCheckFindsEmptySpacedAndWrongPrefixValues() {
    #expect(PasteCheck.problem(in: "", expectedPrefix: nil, allowSpaces: false) != nil)
    #expect(PasteCheck.problem(in: "safeKey demo item", expectedPrefix: nil, allowSpaces: false) != nil)
    #expect(PasteCheck.problem(in: "correct horse battery", expectedPrefix: nil, allowSpaces: true) == nil)
    #expect(PasteCheck.problem(in: "abc123", expectedPrefix: nil, allowSpaces: false) == nil)
    #expect(PasteCheck.problem(in: "ghp_abc123", expectedPrefix: "sntrys_", allowSpaces: false) != nil)
    #expect(PasteCheck.problem(in: "sntrys_abc123", expectedPrefix: "sntrys_", allowSpaces: false) == nil)
}
