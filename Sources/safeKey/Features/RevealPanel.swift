import AppKit
import SafeKeyDomain
import SafeKeySecurity
import SwiftUI

let secondsBeforeRevealHides = 20.0
let secondsBeforeClipboardClears = 20.0
let concealedPasteboardType = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")

struct RevealPanel: View {
    let vault: Vault
    let name: SecretName
    let callerChain: String
    @State private var revealedKey: String?
    @State private var revealIsOver = false
    @State private var hidesAt = Date.distantFuture

    var body: some View {
        DialogCard {
            if let revealedKey {
                VStack(alignment: .leading, spacing: 0) {
                    BrandHeader(callerChain: callerChain)
                    DialogTitle(title: PanelCopy.Reveal.title, service: name.service, account: name.account)
                    Canvas { context, size in
                        let drawnKey = context.resolve(
                            Text(revealedKey).font(.system(size: 13, design: .monospaced)).foregroundStyle(Palette.textPrimary)
                        )
                        context.draw(drawnKey, in: CGRect(origin: .zero, size: size).insetBy(dx: 12, dy: 11))
                    }
                    .frame(height: 76)
                    .background(Palette.fieldBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Palette.fieldBorder))
                    .accessibilityHidden(true)
                    TimelineView(.periodic(from: hidesAt.addingTimeInterval(-secondsBeforeRevealHides), by: 1)) { timeline in
                        HintLine(
                            symbolName: SymbolName.timer,
                            text: PanelCopy.Reveal.hidesIn(seconds: Int(max(hidesAt.timeIntervalSince(timeline.date), 0).rounded(.up)))
                        )
                    }
                    DialogButtons(
                        secondaryTitle: PanelCopy.Reveal.copy, primaryTitle: PanelCopy.Reveal.done,
                        secondaryAction: copyThenClearClipboardLater, primaryAction: finishReveal)
                }
                .transition(.opacity)
            } else {
                TouchIDState(subtitle: PanelCopy.Reveal.confirm, cancel: cancelDialog).transition(.opacity)
            }
        }
        .onAppear { revealAfterTouchID() }
    }

    func revealAfterTouchID() {
        confirmWithFingerprint(reason: PanelCopy.Reveal.touchIDReason(name)) { authenticatedContext in
            guard let authenticatedContext else {
                shakePanelAndSignalFailure()
                cancelDialog()
                return
            }
            let key: String
            do {
                key = try vault.read(name, unlockedBy: authenticatedContext)
            } catch {
                writeToStandardError(OutputLine.storageError(error))
                shakePanelAndSignalFailure()
                closeDialogThenExit(2)
                return
            }
            SystemSound.success.play()
            hidesAt = Date.now.addingTimeInterval(secondsBeforeRevealHides)
            DispatchQueue.main.asyncAfter(deadline: .now() + secondsBeforeRevealHides, execute: finishReveal)
            withAnimation(.easeOut(duration: 0.28)) { revealedKey = key }
        }
    }

    func finishReveal() {
        guard revealedKey != nil, !revealIsOver else { return }
        revealIsOver = true
        revealedKey = PanelCopy.Reveal.hiddenValue
        print(OutputLine.revealed(name))
        closeDialogThenExit(0)
    }

    func copyThenClearClipboardLater() {
        guard let revealedKey, !revealIsOver else { return }
        let clipboard = NSPasteboard.general
        clipboard.prepareForNewContents(with: .currentHostOnly)
        clipboard.setString(revealedKey, forType: .string)
        clipboard.setString("", forType: concealedPasteboardType)
        let clipboardStateAfterCopy = clipboard.changeCount
        self.revealedKey = nil
        visiblePanel?.orderOut(nil)
        print(OutputLine.copied(name, clipboardClearsInSeconds: Int(secondsBeforeClipboardClears)))
        DispatchQueue.main.asyncAfter(deadline: .now() + secondsBeforeClipboardClears) {
            if clipboard.changeCount == clipboardStateAfterCopy { clipboard.clearContents() }
            exit(0)
        }
    }
}
