public struct StoreRequest: Equatable {
    public let name: SecretName
    public let expectedPrefix: String?
    public let allowSpaces: Bool

    public init?(arguments: [String]) {
        var nameParts: [String] = []
        var expectedPrefix: String?
        var allowSpaces = false
        var remaining = arguments[...]
        while let argument = remaining.popFirst() {
            switch argument {
            case "--allow-spaces": allowSpaces = true
            case "--prefix":
                guard let prefix = remaining.popFirst(), !prefix.isEmpty else { return nil }
                expectedPrefix = prefix
            default: nameParts.append(argument)
            }
        }
        guard nameParts.count == 2, let name = SecretName(service: nameParts[0], account: nameParts[1]) else { return nil }
        self.name = name
        self.expectedPrefix = expectedPrefix
        self.allowSpaces = allowSpaces
    }
}
