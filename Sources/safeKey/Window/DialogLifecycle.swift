import SwiftUI

let secondsTheSuccessStateStays = 1.1
let secondsTheClosingAnimationTakes = 0.25

final class DialogLifecycle: ObservableObject {
    static let shared = DialogLifecycle()
    @Published var isClosing = false
}

func closeDialogThenExit(_ exitCode: Int32) {
    withAnimation(.easeInOut(duration: 0.23)) { DialogLifecycle.shared.isClosing = true }
    DispatchQueue.main.asyncAfter(deadline: .now() + secondsTheClosingAnimationTakes) { exit(exitCode) }
}

func cancelDialog() {
    print(OutputLine.cancelled)
    closeDialogThenExit(1)
}

func closeAfterShowingSuccess() {
    DispatchQueue.main.asyncAfter(deadline: .now() + secondsTheSuccessStateStays) { closeDialogThenExit(0) }
}
