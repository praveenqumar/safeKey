import LocalAuthentication
import SafeKeyDomain
import SafeKeySecurity
import SwiftUI

struct StorePanel: View {
    let vault: Vault
    let request: StoreRequest
    let replacesExistingValue: Bool
    let callerChain: String
    @State private var phase = DialogPhase.entry
    @State private var typedKey = ""
    @State private var keyIsVisible = false
    @State private var problem: String?
    @State private var userCancelledTouchID = false
    @FocusState private var keyFieldHasFocus: Bool

    var trimmedKey: String { typedKey.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        DialogCard {
            switch phase {
            case .entry: entryState.transition(.opacity)
            case .touchID: TouchIDState(subtitle: PanelCopy.Store.confirm, cancel: cancelTouchIDAndClearTheField).transition(.opacity)
            case .success: SuccessState(title: PanelCopy.Store.doneTitle, subtitle: PanelCopy.Store.doneSubtitle).transition(.opacity)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in setKeyVisible(false) }
    }

    var entryState: some View {
        VStack(alignment: .leading, spacing: 0) {
            BrandHeader(callerChain: callerChain)
            DialogTitle(title: PanelCopy.Store.title, service: request.name.service, account: request.name.account)
            HStack(spacing: 10) {
                Image(systemName: SymbolName.lock).font(.system(size: 14)).foregroundStyle(Palette.fieldIcon)
                Group {
                    if keyIsVisible {
                        TextField(PanelCopy.Store.placeholder, text: $typedKey)
                    } else {
                        SecureField(PanelCopy.Store.placeholder, text: $typedKey)
                    }
                }
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .focused($keyFieldHasFocus)
                .onSubmit(saveAfterTouchID)
                .onChange(of: typedKey) { problem = nil }
                Button {
                    setKeyVisible(!keyIsVisible)
                    keyFieldHasFocus = true
                } label: {
                    Image(systemName: keyIsVisible ? SymbolName.eyeSlash : SymbolName.eye).font(.system(size: 14)).foregroundStyle(
                        Palette.fieldIcon)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(keyIsVisible ? PanelCopy.Store.hideKey : PanelCopy.Store.showKey)
            }
            .padding(.horizontal, 12)
            .frame(height: 43)
            .background(Palette.fieldBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(keyFieldHasFocus ? Palette.focusBorder : Palette.fieldBorder)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(Palette.focusRing.opacity(keyFieldHasFocus ? 0.19 : 0), lineWidth: 3)
                    .padding(-3)
            )
            HintLine(
                symbolName: SymbolName.shield,
                text: problem ?? (replacesExistingValue ? PanelCopy.Store.hintReplace : PanelCopy.Store.hintNew),
                isProblem: problem != nil
            )
            DialogButtons(primaryTitle: PanelCopy.Store.save, primaryIsEnabled: !typedKey.isEmpty, primaryAction: saveAfterTouchID)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { keyFieldHasFocus = true }
        }
    }

    func setKeyVisible(_ visible: Bool) {
        keyIsVisible = visible
        hidePanelFromScreenCapture(visible)
    }

    func cancelTouchIDAndClearTheField() {
        userCancelledTouchID = true
        typedKey = ""
        FingerprintPrompt.shared.contextWaitingForFinger?.invalidate()
    }

    func returnToEntry(showing problemToShow: String?) {
        withAnimation(.easeOut(duration: 0.28)) { phase = .entry }
        problem = problemToShow
        keyFieldHasFocus = true
    }

    func saveAfterTouchID() {
        guard phase == .entry, !typedKey.isEmpty else { return }
        let keyToStore = trimmedKey
        problem = PasteCheck.problem(in: keyToStore, expectedPrefix: request.expectedPrefix, allowSpaces: request.allowSpaces)
            .map(PanelCopy.Store.pasteProblem)
        guard problem == nil else {
            shakePanelAndSignalFailure()
            return
        }
        setKeyVisible(false)
        userCancelledTouchID = false
        withAnimation(.easeOut(duration: 0.28)) { phase = .touchID }
        confirmWithFingerprint(reason: PanelCopy.Store.touchIDReason(request.name)) { authenticatedContext in
            guard let authenticatedContext else {
                if !userCancelledTouchID { shakePanelAndSignalFailure() }
                returnToEntry(showing: userCancelledTouchID ? nil : PanelCopy.touchIDNotConfirmed)
                return
            }
            do {
                try vault.store(keyToStore, as: request.name, unlockedBy: authenticatedContext)
            } catch {
                writeToStandardError(OutputLine.storageError(error))
                shakePanelAndSignalFailure()
                returnToEntry(showing: PanelCopy.Store.notSaved(error))
                return
            }
            print(OutputLine.stored(request.name))
            typedKey = ""
            SystemSound.success.play()
            withAnimation(.easeOut(duration: 0.28)) { phase = .success }
            closeAfterShowingSuccess()
        }
    }
}
