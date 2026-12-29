import SwiftUI

struct TouchIDState: View {
    let subtitle: String
    let cancel: () -> Void
    @ObservedObject private var fingerprintPrompt = FingerprintPrompt.shared
    @State private var tracedPortion = 0.0

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                FingerprintDrawing(drawnPortion: 1, color: Palette.fingerprintBase)
                FingerprintDrawing(drawnPortion: tracedPortion, color: Palette.alert)
                    .shadow(color: Palette.alertGlow, radius: 5)
                if let fingerprintContext = fingerprintPrompt.contextWaitingForFinger {
                    EmbeddedFingerprintSensor(fingerprintContext: fingerprintContext)
                        .id(ObjectIdentifier(fingerprintContext))
                        .frame(width: 68, height: 68)
                        .opacity(0.02)
                }
            }
            Text(PanelCopy.useTouchID).font(.system(size: 20, weight: .semibold)).tracking(-0.5).padding(.top, 18).padding(.bottom, 7)
            Text(subtitle).font(.system(size: 13)).foregroundStyle(Palette.textSecondary)
            Button(PanelCopy.cancel, action: cancel)
                .buttonStyle(.plain)
                .font(.system(size: 13))
                .foregroundStyle(Palette.textButton)
                .keyboardShortcut(.cancelAction)
                .padding(.top, 24)
        }
        .frame(maxWidth: .infinity, minHeight: 232)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5)) { tracedPortion = 1 }
        }
    }
}
