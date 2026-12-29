import SwiftUI

struct BrandHeader: View {
    let callerChain: String
    @State private var showsRequestDetails = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                HStack(spacing: 6) {
                    KeyLogo()
                        .stroke(Palette.brandMark, style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round))
                        .frame(width: 17, height: 17)
                    Text(PanelCopy.brand)
                        .font(.system(size: 13, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(Palette.brandText)
                }
                Spacer()
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { showsRequestDetails.toggle() }
                } label: {
                    Image(systemName: SymbolName.info).font(.system(size: 15)).foregroundStyle(Palette.infoButton)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(PanelCopy.requestDetails)
            }
            .padding(.bottom, 23)
            if showsRequestDetails {
                VStack(alignment: .leading, spacing: 5) {
                    Text(PanelCopy.requestedBy(callerChain)).font(.system(size: 12)).foregroundStyle(Palette.detailsText)
                    Text(PanelCopy.shownPath(FileManager.default.currentDirectoryPath))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Palette.detailsPath)
                }
                .padding(.vertical, 11)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.detailsBackground, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .padding(.bottom, 18)
            }
        }
    }
}

struct DialogTitle: View {
    let title: String
    let service: String
    let account: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 23, weight: .semibold)).tracking(-0.65)
            HStack(spacing: 8) {
                Text(service).foregroundStyle(Palette.nameService)
                Text("/").foregroundStyle(Palette.nameSeparator)
                Text(account).fontWeight(.medium).foregroundStyle(Palette.textStrong)
            }
            .font(.system(size: 13))
            .padding(.top, 7)
            .padding(.bottom, 21)
        }
    }
}

struct HintLine: View {
    let symbolName: String
    let text: String
    var isProblem = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: isProblem ? SymbolName.warning : symbolName).font(.system(size: 11))
            Text(text).font(.system(size: 11.5))
        }
        .foregroundStyle(isProblem ? Palette.alert : Palette.textHint)
        .padding(.top, 11)
        .padding(.horizontal, 1)
    }
}

enum DialogButtonRole {
    case secondary, primary, destructive
}

struct DialogButtonStyle: ButtonStyle {
    let role: DialogButtonRole
    @Environment(\.isEnabled) private var isEnabled

    var fill: Color {
        guard isEnabled else { return Palette.buttonDisabled }
        switch role {
        case .secondary: return Palette.buttonSecondary
        case .primary: return Palette.accent
        case .destructive: return Palette.destructive
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(isEnabled ? Palette.textPrimary : Palette.textDisabled)
            .frame(maxWidth: .infinity)
            .frame(height: 35)
            .background(fill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

struct DialogButtons: View {
    var secondaryTitle = PanelCopy.cancel
    let primaryTitle: String
    var primaryRole = DialogButtonRole.primary
    var primaryIsEnabled = true
    var secondaryAction: () -> Void = cancelDialog
    let primaryAction: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(secondaryTitle, action: secondaryAction)
                .buttonStyle(DialogButtonStyle(role: .secondary))
                .keyboardShortcut(.cancelAction)
            Button(action: primaryAction) {
                HStack(spacing: 8) {
                    Text(primaryTitle)
                    Image(systemName: SymbolName.returnKey).font(.system(size: 11)).opacity(0.7)
                }
            }
            .buttonStyle(DialogButtonStyle(role: primaryRole))
            .keyboardShortcut(.defaultAction)
            .disabled(!primaryIsEnabled)
        }
        .padding(.top, 22)
    }
}
