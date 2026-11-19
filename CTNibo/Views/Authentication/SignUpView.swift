import SwiftUI

struct SignUpView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var fullName = ""
    @State private var username = ""
    @State private var rollNumber = ""
    @State private var selectedRole: UserRole = .cr
    @State private var selectedBatch: Batch = .batch2k23
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    CTNiboLogoView(size: 64)

                    Text("Create Account")
                        .font(.title.weight(.bold))
                        .foregroundColor(AppTheme.primaryText)

                    Text("Register as a KUET CSE CR or ACR")
                        .font(.body)
                        .foregroundColor(AppTheme.secondaryText)
                }
                .padding(.top, 8)

                VStack(spacing: 14) {
                    CustomTextField(
                        title: "Full Name",
                        placeholder: "",
                        text: $fullName,
                        autocapitalization: .words
                    )

                    CustomTextField(
                        title: "Username",
                        placeholder: "",
                        text: $username,
                        autocapitalization: .never
                    )

                    CustomTextField(
                        title: "Roll Number",
                        placeholder: "",
                        text: $rollNumber,
                        keyboardType: .numberPad,
                        autocapitalization: .never
                    )

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Role")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(AppTheme.primaryText)

                            Picker("Role", selection: $selectedRole) {
                                ForEach(UserRole.allCases) { role in
                                    Text(role.rawValue).tag(role)
                                }
                            }
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppTheme.surfaceMuted)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Batch")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(AppTheme.primaryText)

                            Picker("Batch", selection: $selectedBatch) {
                                ForEach(Batch.allCases) { batch in
                                    Text(batch.rawValue).tag(batch)
                                }
                            }
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppTheme.surfaceMuted)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                        }
                    }

                    CustomTextField(
                        title: "Email Address",
                        placeholder: "",
                        text: $email,
                        keyboardType: .emailAddress,
                        autocapitalization: .never
                    )

                    PasswordField(
                        title: "Password",
                        placeholder: "",
                        text: $password,
                        showLeadingIcon: false
                    )
                }
                .padding(18)
                .background(AppTheme.surface)
                .cornerRadius(18)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(AppTheme.border, lineWidth: 1)
                )

                if let error = authViewModel.errorMessage {
                    Text(error)
                        .font(.footnote.weight(.medium))
                        .foregroundColor(AppTheme.danger)
                        .multilineTextAlignment(.center)
                }

                if let success = authViewModel.successMessage {
                    Text(success)
                        .font(.footnote.weight(.medium))
                        .foregroundColor(AppTheme.success)
                        .multilineTextAlignment(.center)
                }

                CustomButton(
                    title: "Sign Up",
                    systemImage: "person.badge.plus",
                    isLoading: authViewModel.isLoading
                ) {
                    Task {
                        await authViewModel.signUp(
                            fullName: fullName,
                            username: username,
                            rollNumber: rollNumber,
                            role: selectedRole,
                            batch: selectedBatch,
                            email: email,
                            password: password
                        )
                    }
                }

                HStack(spacing: 4) {
                    Text("Already have an account?")
                        .foregroundColor(AppTheme.secondaryText)
                    Button("Sign In") {
                        authViewModel.clearMessages()
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.primaryAccent)
                }
                .font(.subheadline)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }
}
