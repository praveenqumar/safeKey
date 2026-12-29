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
                    let listing = try vault.listing(unlockedBy: authenticatedContext)
                    listing.names.forEach { print(OutputLine.listed($0)) }
                    listing.unreadableFileNames.forEach { writeToStandardError(OutputLine.unreadableItemFile($0)) }
                    closeDialogThenExit(0)
                } catch {
                    writeToStandardError(OutputLine.storageError(error))
                    closeDialogThenExit(2)
                }
            }
        }
    }
}
