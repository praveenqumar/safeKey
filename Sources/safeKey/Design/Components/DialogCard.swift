import SwiftUI

struct DialogCard<Content: View>: View {
    @ViewBuilder let content: Content
    @ObservedObject private var lifecycle = DialogLifecycle.shared
    @State private var hasOpened = false

    var isShown: Bool { hasOpened && !lifecycle.isClosing }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(EdgeInsets(top: 23, leading: 24, bottom: 21, trailing: 24))
            .frame(width: dialogWidth)
            .background(
                LinearGradient(
                    stops: [.init(color: Palette.cardTop, location: 0), .init(color: Palette.cardBottom, location: 0.75)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 23, style: .continuous)
            )
            .overlay(RoundedRectangle(cornerRadius: 23, style: .continuous).strokeBorder(Palette.cardBorder))
            .shadow(color: .black.opacity(0.5), radius: 37, y: 30)
            .shadow(color: .black.opacity(0.2), radius: 9, y: 8)
            .scaleEffect(isShown ? 1 : 0.96)
            .offset(y: isShown ? 0 : (lifecycle.isClosing ? 5 : 8))
            .opacity(isShown ? 1 : 0)
            .padding(.top, spaceAboveDialogInCanvas)
            .frame(width: transparentCanvasSize.width, height: transparentCanvasSize.height, alignment: .top)
            .font(.system(size: 13))
            .foregroundStyle(Palette.textPrimary)
            .onAppear {
                withAnimation(.spring(duration: 0.32, bounce: 0.3)) { hasOpened = true }
            }
    }
}
