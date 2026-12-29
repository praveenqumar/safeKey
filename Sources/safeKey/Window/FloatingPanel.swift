import AppKit
import SwiftUI

let dialogWidth: CGFloat = 370
let transparentCanvasSize = CGSize(width: 520, height: 780)
let spaceAboveDialogInCanvas: CGFloat = 60

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

var visiblePanel: FloatingPanel?

func hidePanelFromScreenCapture(_ hidden: Bool) {
    visiblePanel?.sharingType = hidden ? .none : .readOnly
}

func presentPanel<Content: View>(_ content: Content, hiddenFromScreenCapture: Bool) {
    let panel = FloatingPanel(
        contentRect: NSRect(origin: .zero, size: transparentCanvasSize),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
    )
    panel.contentView = NSHostingView(rootView: content)
    panel.appearance = NSAppearance(named: .darkAqua)
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.level = .floating
    panel.hidesOnDeactivate = false
    panel.isMovableByWindowBackground = true
    if let screenFrame = NSScreen.main?.visibleFrame {
        panel.setFrameOrigin(
            NSPoint(
                x: screenFrame.midX - transparentCanvasSize.width / 2,
                y: screenFrame.maxY - transparentCanvasSize.height - screenFrame.height * 0.14 + spaceAboveDialogInCanvas
            ))
    }
    visiblePanel = panel
    hidePanelFromScreenCapture(hiddenFromScreenCapture)
    panel.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
}
