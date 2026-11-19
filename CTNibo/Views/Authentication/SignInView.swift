import SwiftUI

struct SignInView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    @State private var username = ""
    @State private var password = ""
    @State private var showSignUp = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        CTNiboLogoView(size: 74)

                        Text("Welcome Back")
                            .font(.title.weight(.bold))
                            .foregroundColor(AppTheme.primaryText)

                        Text("Sign in with your CTNibo username")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.secondaryText)
                    }
                    .padding(.top, 24)

                    VStack(spacing: 16) {
                        CustomTextField(
                            title: "Username",
                            placeholder: "",
                            systemImage: "person.fill",
                            text: $username,
                            autocapitalization: .never
                        )

                        PasswordField(
                            title: "Password",
                            placeholder: "",
                            text: $password
                        )
                    }
                    .padding(20)
                    .background(AppTheme.surface)
                    .cornerRadius(18)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(AppTheme.border, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 3)

                    if let error = authViewModel.errorMessage {
                        Text(error)
                            .font(.footnote.weight(.medium))
                            .foregroundColor(AppTheme.danger)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    CustomButton(
                        title: "Sign In",
                        systemImage: "arrow.right.circle.fill",
                        isLoading: authViewModel.isLoading
                    ) {
                        Task {
                            await authViewModel.signIn(username: username, password: password)
                        }
                    }

                    HStack(spacing: 4) {
                        Text("Don't have an account?")
                            .foregroundColor(AppTheme.secondaryText)
                        Button("Sign Up") {
                            authViewModel.clearMessages()
                            showSignUp = true
                        }
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.primaryAccent)
                    }
                    .font(.subheadline)
                    .padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationDestination(isPresented: $showSignUp) {
                SignUpView()
            }
        }
    }
}
