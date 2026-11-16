import SwiftUI

struct CustomTextField: View {
    let title: String
    let placeholder: String
    var systemImage: String? = nil
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var autocapitalization: TextInputAutocapitalization = .sentences
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(AppTheme.primaryText)

            HStack(spacing: 10) {
                if let systemImage, !systemImage.isEmpty {
                    Image(systemName: systemImage)
                        .foregroundColor(AppTheme.primaryAccent.opacity(0.85))
                        .frame(width: 20)
                }

                TextField(placeholder, text: $text)
                    .font(.body)
                    .focused($isFocused)
                    .keyboardType(keyboardType)
                    .textInputAutocapitalization(autocapitalization)
                    .autocorrectionDisabled()
                    .foregroundColor(AppTheme.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
