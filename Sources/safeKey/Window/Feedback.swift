import AppKit

func shakePanelAndSignalFailure() {
    SystemSound.failure.play()
    NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    guard let panel = visiblePanel else { return }
    let restingFrame = panel.frame
    let shakeDistance = dialogWidth * 0.035
    let shakePath = CGMutablePath()
    shakePath.move(to: restingFrame.origin)
    for _ in 0..<3 {
        shakePath.addLine(to: CGPoint(x: restingFrame.minX - shakeDistance, y: restingFrame.minY))
        shakePath.addLine(to: CGPoint(x: restingFrame.minX + shakeDistance, y: restingFrame.minY))
    }
    shakePath.addLine(to: restingFrame.origin)
    let shake = CAKeyframeAnimation()
    shake.path = shakePath
    shake.duration = 0.35
    panel.animations = ["frameOrigin": shake]
    panel.animator().setFrameOrigin(restingFrame.origin)
}
