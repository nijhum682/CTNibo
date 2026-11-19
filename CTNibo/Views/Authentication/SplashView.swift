import SwiftUI

struct SplashView: View {
    @State private var scale: CGFloat = 0.88
    @State private var opacity: Double = 0.0

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 18) {
                CTNiboLogoView(size: 96)

                Text("CTNibo")
                    .font(.largeTitle.weight(.bold))
                    .foregroundColor(AppTheme.primaryText)

                Text("KUET CSE Room & CT Reservation")
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.secondaryText)

                ProgressView()
                    .tint(AppTheme.primaryAccent)
                    .padding(.top, 12)
            }
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeOut(duration: 0.45)) {
                    scale = 1.0
                    opacity = 1.0
                }
            }
        }
    }
}
