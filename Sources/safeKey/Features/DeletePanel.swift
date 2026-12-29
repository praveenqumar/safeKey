import SafeKeyDomain
import SafeKeySecurity
import SwiftUI

struct DeletePanel: View {
    let vault: Vault
    let name: SecretName
    let callerChain: String
    @State private var phase = DialogPhase.entry
    @State private var problem: String?
    @State private var userCancelledTouchID = false

    var body: some View {
        DialogCard {
            switch phase {
            case .entry:
                VStack(alignment: .leading, spacing: 0) {
                    BrandHeader(callerChain: callerChain)
                    DialogTitle(title: PanelCopy.Delete.title, service: name.service, account: name.account)
                    HintLine(symbolName: SymbolName.trash, text: problem ?? PanelCopy.Delete.hint, isProblem: problem != nil)
                        .padding(.top, -11)
                    DialogButtons(primaryTitle: PanelCopy.Delete.delete, primaryRole: .destructive, primaryAction: deleteAfterTouchID)
                }
                .transition(.opacity)
            case .touchID:
                TouchIDState(subtitle: PanelCopy.Delete.confirm, cancel: cancelTouchID).transition(.opacity)
            case .success:
                SuccessState(title: PanelCopy.Delete.doneTitle, subtitle: PanelCopy.Delete.doneSubtitle).transition(.opacity)
            }
        }
    }

    func cancelTouchID() {
        userCancelledTouchID = true
        FingerprintPrompt.shared.contextWaitingForFinger?.invalidate()
    }

    func deleteAfterTouchID() {
        guard phase == .entry else { return }
        userCancelledTouchID = false
        withAnimation(.easeOut(duration: 0.28)) { phase = .touchID }
        confirmWithFingerprint(reason: PanelCopy.Delete.touchIDReason(name)) { authenticatedContext in
            guard authenticatedContext != nil else {
                if !userCancelledTouchID { shakePanelAndSignalFailure() }
                problem = userCancelledTouchID ? nil : PanelCopy.touchIDNotConfirmed
                withAnimation(.easeOut(duration: 0.28)) { phase = .entry }
                return
            }
            do {
                try vault.delete(name)
            } catch {
                writeToStandardError(OutputLine.storageError(error.localizedDescription))
                closeDialogThenExit(2)
                return
            }
            print(OutputLine.deleted(name))
            SystemSound.success.play()
            withAnimation(.easeOut(duration: 0.28)) { phase = .success }
            closeAfterShowingSuccess()
        }
    }
}
