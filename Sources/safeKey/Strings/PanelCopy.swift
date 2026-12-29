import SafeKeyDomain

enum PanelCopy {
    static let brand = "safeKey"
    static let cancel = "Cancel"
    static let useTouchID = "Use Touch ID"
    static let touchIDNotConfirmed = "Touch ID was not confirmed."
    static let requestDetails = "Request details"

    static func requestedBy(_ callerChain: String) -> String { "Requested by \(callerChain)" }
    static func shownPath(_ path: String) -> String {
        RunRequest.textForDisplay(path, atMost: RunRequest.mostCharactersOfAPathThePanelShows)
    }
    static func displayName(_ name: SecretName) -> String { "\(name.service) / \(name.account)" }

    enum Store {
        static let title = "Save key"
        static let placeholder = "Paste or type a key"
        static let showKey = "Show key"
        static let hideKey = "Hide key"
        static let hintNew = "Locked in safeKey’s private Keychain."
        static let hintReplace = "This will replace the existing key."
        static let save = "Save"
        static let confirm = "Confirm to save your key."
        static let doneTitle = "Key saved"
        static let doneSubtitle = "Locked with Touch ID."
        static func notSaved(_ error: Error) -> String { "Not saved: \(error)" }
        static func pasteProblem(_ problem: PasteProblem) -> String {
            switch problem {
            case .empty: return "Paste a value first."
            case .hasSpaceOrLineBreak: return "Not a key: it has a space or a line break."
            case .doesNotStartWith(let expectedPrefix):
                let shownPrefix = RunRequest.textForDisplay(expectedPrefix, atMost: RunRequest.mostCharactersOfAPlainValueThePanelShows)
                return "Expected a value that starts with \(shownPrefix)"
            }
        }
        static func touchIDReason(_ name: SecretName) -> String { "save \(displayName(name))" }
    }

    enum Reveal {
        static let title = "Your key"
        static let hiddenValue = "••••••••••••"
        static let copy = "Copy"
        static let done = "Done"
        static let confirm = "Confirm to reveal your key."
        static func hidesIn(seconds: Int) -> String { "Hides in \(seconds) seconds." }
        static func touchIDReason(_ name: SecretName) -> String { "reveal \(displayName(name))" }
    }

    enum Delete {
        static let title = "Delete key"
        static let hint = "This removes the key from this Mac."
        static let delete = "Delete"
        static let confirm = "Confirm to delete your key."
        static let doneTitle = "Key deleted"
        static let doneSubtitle = "Removed from this Mac."
        static func touchIDReason(_ name: SecretName) -> String { "delete \(displayName(name))" }
    }

    enum List {
        static let confirm = "Confirm to list your keys."
        static let touchIDReason = "list the names of your keys"
    }

    enum Run {
        static let title = "Allow keys"
        static let confirm = "Confirm to give these keys to the command."
        static func envFile(_ path: String, variableCount: Int) -> String {
            "\(variableCount) variable\(variableCount == 1 ? "" : "s") from \(shownPath(path))"
        }
        static func reference(_ reference: SecretReference) -> String { "\(reference.variable) ← \(displayName(reference.secret))" }
        static func plainEntry(_ entry: EnvironmentEntry) -> String {
            let shownValue = RunRequest.textForDisplay(entry.value, atMost: RunRequest.mostCharactersOfAPlainValueThePanelShows)
            return "\(entry.variable) = \(shownValue)"
        }
        static func touchIDReason(command: String) -> String { "give keys to \(command)" }
    }

    enum EditMenu {
        static let title = "Edit"
        static let paste = "Paste"
        static let selectAll = "Select All"
    }
}
