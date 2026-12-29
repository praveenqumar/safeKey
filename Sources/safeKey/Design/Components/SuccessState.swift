import SwiftUI

struct SuccessState: View {
    let title: String
    let subtitle: String
    @State private var hasPopped = false
    @State private var checkDrawnPortion = 0.0

    var body: some View {
        VStack(spacing: 0) {
            CheckMark()
                .trim(from: 0, to: checkDrawnPortion)
                .stroke(Palette.success, style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                .frame(width: 34, height: 34)
                .frame(width: 62, height: 62)
                .background(Palette.successBackground, in: Circle())
                .scaleEffect(hasPopped ? 1 : 0.65)
                .opacity(hasPopped ? 1 : 0)
            Text(title).font(.system(size: 20, weight: .semibold)).tracking(-0.5).padding(.top, 18).padding(.bottom, 7)
            Text(subtitle).font(.system(size: 13)).foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 232)
        .onAppear {
            withAnimation(.spring(duration: 0.4, bounce: 0.45)) { hasPopped = true }
            withAnimation(.easeInOut(duration: 0.35).delay(0.1)) { checkDrawnPortion = 1 }
        }
    }
}
