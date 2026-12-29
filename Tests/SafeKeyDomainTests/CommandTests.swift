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
