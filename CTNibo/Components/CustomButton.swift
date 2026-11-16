import SwiftUI

struct CustomButton: View {
    let title: String
    var systemImage: String? = nil
    var isLoading: Bool = false
    var isDisabled: Bool = false
    var style: ButtonStyleType = .primary
    let action: () -> Void

    enum ButtonStyleType {
        case primary
        case secondary
        case danger
    }

    private var backgroundColor: Color {
        switch style {
        case .primary: return AppTheme.primaryAccent
        case .secondary: return AppTheme.surfaceMuted
        case .danger: return AppTheme.danger
        }
    }

    private var foregroundColor: Color {
        switch style {
        case .primary, .danger: return .white
        case .secondary: return AppTheme.primaryText
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(foregroundColor)
                } else {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .font(.body.weight(.semibold))
                    }
                    Text(title)
                        .font(.body.weight(.semibold))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundColor(foregroundColor)
            .background(isDisabled || isLoading ? backgroundColor.opacity(0.55) : backgroundColor)
            .cornerRadius(14)
            .shadow(color: style == .primary ? AppTheme.primaryAccent.opacity(0.18) : .clear, radius: 6, x: 0, y: 3)
        }
        .disabled(isDisabled || isLoading)
    }
}
