import SwiftUI

struct PasswordField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var showLeadingIcon: Bool = true
    @State private var isSecured: Bool = true
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(AppTheme.primaryText)

            HStack(spacing: 10) {
                if showLeadingIcon {
                    Image(systemName: "lock.fill")
                        .foregroundColor(AppTheme.primaryAccent.opacity(0.85))
                        .frame(width: 20)
                }

                Group {
                    if isSecured {
                        SecureField(placeholder, text: $text)
                            .focused($isFocused)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        TextField(placeholder, text: $text)
                            .focused($isFocused)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }
                .font(.body)
                .textContentType(.oneTimeCode)
                .foregroundColor(AppTheme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isSecured.toggle()
                    }
                } label: {
                    Image(systemName: isSecured ? "eye.slash.fill" : "eye.fill")
                        .foregroundColor(AppTheme.secondaryText)
                        .frame(width: 24, height: 24)
                }
                .accessibilityLabel(isSecured ? "Show password" : "Hide password")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(AppTheme.surfaceMuted)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isFocused ? AppTheme.primaryAccent : AppTheme.border, lineWidth: 1)
            )
        }
    }
}
