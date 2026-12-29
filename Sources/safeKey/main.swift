import AppKit
import SafeKeyDomain
import SafeKeySecurity

func runApplication(presenting panel: PanelNeeded, vault: Vault) -> Never {
    let application = NSApplication.shared
    application.setActivationPolicy(.accessory)
    installEditMenuSoPasteShortcutWorks()
    let callerChain = CallerChain.observed()
    switch panel {
    case .store(let request, let replacesExistingValue):
        presentPanel(
            StorePanel(vault: vault, request: request, replacesExistingValue: replacesExistingValue, callerChain: callerChain),
            hiddenFromScreenCapture: false
        )
    case .reveal(let name):
        presentPanel(RevealPanel(vault: vault, name: name, callerChain: callerChain), hiddenFromScreenCapture: true)
    case .delete(let name):
        presentPanel(DeletePanel(vault: vault, name: name, callerChain: callerChain), hiddenFromScreenCapture: false)
    case .list:
        presentPanel(ListPanel(vault: vault), hiddenFromScreenCapture: false)
    case .run(let run):
        presentPanel(RunPanel(vault: vault, run: run, callerChain: callerChain), hiddenFromScreenCapture: false)
    }
    application.run()
    exit(0)
}

var noCoreDumps = rlimit(rlim_cur: 0, rlim_max: 0)
setrlimit(RLIMIT_CORE, &noCoreDumps)

let vault = Vault()
let parsedCommand = Command(arguments: Array(CommandLine.arguments.dropFirst()))
let step = parsedCommand.map { nextStepOrStorageError(for: $0, in: vault) } ?? .exit(code: 2, standardError: OutputLine.usageLines)

switch step {
case .exit(let code, let standardOutput, let standardError):
    for line in standardOutput { print(line) }
    standardError.forEach(writeToStandardError)
    exit(code)
case .exec(let run):
    replaceThisProcess(with: run, secrets: [:])
case .present(let panel):
    runApplication(presenting: panel, vault: vault)
}
