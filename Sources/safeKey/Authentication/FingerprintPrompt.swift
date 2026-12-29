import LocalAuthentication
import LocalAuthenticationEmbeddedUI
import SwiftUI

final class FingerprintPrompt: ObservableObject {
    static let shared = FingerprintPrompt()
    @Published var contextWaitingForFinger: LAContext?
    var requestToStartWhenTheSensorIsOnScreen: (() -> Void)?

    func sensorIsOnScreen() {
        let request = requestToStartWhenTheSensorIsOnScreen
        requestToStartWhenTheSensorIsOnScreen = nil
        request?()
    }
}

final class SensorHostView: NSView {
    var whenOnScreenInTheKeyWindow: (() -> Void)?
    var keyWindowObserver: NSObjectProtocol?

    deinit { stopObservingTheKeyWindow() }

    func stopObservingTheKeyWindow() {
        keyWindowObserver.map(NotificationCenter.default.removeObserver)
        keyWindowObserver = nil
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        stopObservingTheKeyWindow()
        guard let window else { return }
        if window.isKeyWindow {
            reportOnTheNextMainQueueTurn()
        } else {
            keyWindowObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didBecomeKeyNotification, object: window, queue: .main
            ) { [weak self] _ in self?.reportOnTheNextMainQueueTurn() }
        }
    }

    func reportOnTheNextMainQueueTurn() {
        stopObservingTheKeyWindow()
        let report = whenOnScreenInTheKeyWindow
        whenOnScreenInTheKeyWindow = nil
        DispatchQueue.main.async { report?() }
    }
}

struct EmbeddedFingerprintSensor: NSViewRepresentable {
    let fingerprintContext: LAContext

    func makeNSView(context _: Context) -> SensorHostView {
        let host = SensorHostView()
        let sensor = LAAuthenticationView(context: fingerprintContext, controlSize: .large)
        sensor.frame = host.bounds
        sensor.autoresizingMask = [.width, .height]
        host.addSubview(sensor)
        host.whenOnScreenInTheKeyWindow = { FingerprintPrompt.shared.sensorIsOnScreen() }
        return host
    }

    func updateNSView(_: SensorHostView, context _: Context) {}
}

let secondsBeforeRetryAfterASystemCancel = 0.3

func evaluateFingerprint(
    in fingerprintContext: LAContext, reason: String, retriesAfterSystemCancel: Int, whenDone: @escaping (LAContext?) -> Void
) {
    fingerprintContext.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { confirmed, evaluationError in
        DispatchQueue.main.async {
            let aNewerPromptReplacedThisOne = FingerprintPrompt.shared.contextWaitingForFinger !== fingerprintContext
            guard !aNewerPromptReplacedThisOne else { return }
            let systemCancelled = (evaluationError as? LAError)?.code == .systemCancel
            if systemCancelled, retriesAfterSystemCancel > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + secondsBeforeRetryAfterASystemCancel) {
                    evaluateFingerprint(
                        in: fingerprintContext, reason: reason, retriesAfterSystemCancel: retriesAfterSystemCancel - 1, whenDone: whenDone
                    )
                }
                return
            }
            if let evaluationError {
                writeToStandardError(OutputLine.touchIDError(code: (evaluationError as NSError).code, description: evaluationError.localizedDescription))
            }
            FingerprintPrompt.shared.contextWaitingForFinger = nil
            FingerprintPrompt.shared.requestToStartWhenTheSensorIsOnScreen = nil
            whenDone(confirmed ? fingerprintContext : nil)
        }
    }
}

func confirmWithFingerprint(reason: String, whenDone: @escaping (LAContext?) -> Void) {
    let fingerprintContext = LAContext()
    FingerprintPrompt.shared.requestToStartWhenTheSensorIsOnScreen = {
        evaluateFingerprint(in: fingerprintContext, reason: reason, retriesAfterSystemCancel: 1, whenDone: whenDone)
    }
    FingerprintPrompt.shared.contextWaitingForFinger = fingerprintContext
}
