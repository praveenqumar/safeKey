import SafeKeyDomain
import SafeKeySecurity
import SwiftUI

struct RunPanel: View {
    let vault: Vault
    let run: RunAwaitingApproval
    let callerChain: String
    let tallestPlainEntriesBox: CGFloat = 64

    var body: some View {
        DialogCard {
            BrandHeader(callerChain: callerChain)
            Text(PanelCopy.Run.title).font(.system(size: 23, weight: .semibold)).tracking(-0.65).padding(.bottom, 12)
            detailBox(tallest: .infinity) {
                Text(run.request.commandForDisplay(executablePath: run.executable.path)).fixedSize(horizontal: false, vertical: true)
            }
            HintLine(
                symbolName: SymbolName.document,
                text: PanelCopy.Run.envFile(run.envFilePath, variableCount: run.request.entries.count)
            )
            .padding(.bottom, 8)
            detailBox(tallest: .infinity) {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(run.request.references, id: \.variable) { reference in
                        Text(PanelCopy.Run.reference(reference)).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if !run.request.plainEntries.isEmpty {
                detailBox(tallest: tallestPlainEntriesBox) {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(run.request.plainEntries, id: \.variable) { entry in
                            Text(PanelCopy.Run.plainEntry(entry)).lineLimit(1).foregroundStyle(Palette.textHint)
                        }
                    }
                }
                .padding(.top, 8)
            }
            TouchIDState(subtitle: PanelCopy.Run.confirm, cancel: cancelDialog)
        }
        .onAppear(perform: giveKeysAfterTouchID)
    }

    func detailBox<Content: View>(tallest: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            content()
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Palette.textStrong)
                .textSelection(.enabled)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: tallest)
        .fixedSize(horizontal: false, vertical: true)
        .background(Palette.fieldBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Palette.fieldBorder))
    }

    func giveKeysAfterTouchID() {
        confirmWithFingerprint(reason: PanelCopy.Run.touchIDReason(command: run.request.command[0])) { authenticatedContext in
            guard let authenticatedContext else {
                shakePanelAndSignalFailure()
                cancelDialog()
                return
            }
            do {
                let secrets = try vault.read(run.request.referencedSecrets, unlockedBy: authenticatedContext)
                visiblePanel?.orderOut(nil)
                replaceThisProcess(with: run, secrets: secrets)
            } catch {
                writeToStandardError(OutputLine.storageError(error))
                closeDialogThenExit(2)
            }
        }
    }
}
