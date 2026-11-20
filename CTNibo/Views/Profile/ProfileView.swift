import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let user = authViewModel.currentUser {
                    VStack(spacing: 10) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 72))
                            .foregroundColor(AppTheme.primaryAccent)

                        Text(user.fullName)
                            .font(.title3.weight(.bold))
                            .foregroundColor(AppTheme.primaryText)

                        Text("@\(user.username)")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.secondaryText)
                    }
                    .padding(.top, 12)

                    VStack(spacing: 12) {
                        profileRow("Role", user.role.fullTitle)
                        Divider()
                        profileRow("Batch", user.batch.displayName)
                        Divider()
                        profileRow("Roll Number", user.rollNumber)
                        Divider()
                        profileRow("Email", user.email)
                    }
                    .padding(18)
                    .background(AppTheme.surface)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, lineWidth: 1))

                    Text("Batch, role, and roll number are verified during registration and cannot be modified directly.")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func profileRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(AppTheme.secondaryText)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(AppTheme.primaryText)
                .multilineTextAlignment(.trailing)
        }
    }
}
