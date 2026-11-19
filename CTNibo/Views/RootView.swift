import SwiftUI

struct RootView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        Group {
            if authViewModel.isCheckingSession {
                SplashView()
            } else if authViewModel.isAuthenticated {
                DashboardView()
            } else {
                SignInView()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: authViewModel.isAuthenticated)
        .animation(.easeInOut(duration: 0.25), value: authViewModel.isCheckingSession)
    }
}
