import SafeKeyDomain
import SafeKeySecurity
import SwiftUI

struct ListPanel: View {
    let vault: Vault

    var body: some View {
        DialogCard {
            TouchIDState(subtitle: PanelCopy.List.confirm, cancel: cancelDialog)
        }
        .onAppear {
            confirmWithFingerprint(reason: PanelCopy.List.touchIDReason) { authenticatedContext in
                guard let authenticatedContext else {
                    shakePanelAndSignalFailure()
                    cancelDialog()
                    return
                }
                do {
                    try vault.names(unlockedBy: authenticatedContext).forEach { print(OutputLine.listed($0)) }
                    closeDialogThenExit(0)
                } catch {
                    writeToStandardError(OutputLine.storageError(error))
                    closeDialogThenExit(2)
                }
            }
        }
    }
}
