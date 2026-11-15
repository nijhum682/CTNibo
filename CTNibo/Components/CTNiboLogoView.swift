import SwiftUI

struct CTNiboLogoView: View {
    var size: CGFloat = 68

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(Color.white)
                .frame(width: size, height: size)
                .shadow(color: AppTheme.primaryAccent.opacity(0.14), radius: 10, x: 0, y: 4)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                        .stroke(AppTheme.border, lineWidth: 1)
                )

            Image("KUETLogo")
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.82, height: size * 0.82)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.18, style: .continuous))
        }
    }
}
