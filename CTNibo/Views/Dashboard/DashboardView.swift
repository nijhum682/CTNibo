import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                headerCard

                Text("Quick Actions")
                    .font(.headline.weight(.bold))
                    .foregroundColor(AppTheme.primaryText)

                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        NavigationLink {
                            CTBookingView()
                        } label: {
                            dashboardTile(
                                title: "CT Room Booking",
                                subtitle: "Reserve 1 or more rooms",
                                color: AppTheme.primaryAccent
                            )
                        }

                        NavigationLink {
                            RegularClassBookingView()
                        } label: {
                            dashboardTile(
                                title: "Regular Class",
                                subtitle: "Weekly semester slot",
                                color: AppTheme.secondaryAccent
                            )
                        }
                    }

                    HStack(spacing: 12) {
                        NavigationLink {
                            RoomAvailabilityView()
                        } label: {
                            dashboardTile(
                                title: "Room Availability",
                                subtitle: "3×3 live room grid",
                                color: Color(red: 0.13, green: 0.65, blue: 0.36)
                            )
                        }

                        NavigationLink {
                            MyBookingsView()
                        } label: {
                            dashboardTile(
                                title: "My Bookings",
                                subtitle: "Batch CT & class list",
                                color: Color(red: 0.36, green: 0.33, blue: 0.78)
                            )
                        }
                    }

                    HStack {
                        Spacer(minLength: 0)
                        NavigationLink {
                            ProfileView()
                        } label: {
                            dashboardTile(
                                title: "Profile",
                                subtitle: "Batch & role details",
                                color: Color(red: 0.28, green: 0.42, blue: 0.58)
                            )
                        }
                        .frame(width: (UIScreen.main.bounds.width - 52) / 2)
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxHeight: .infinity)

                HStack {
                    Spacer()
                    Button {
                        authViewModel.signOut()
                    } label: {
                        Text("Logout")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 11)
                            .background(AppTheme.danger)
                            .cornerRadius(10)
                    }
                    Spacer()
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("CTNibo")
                        .font(.title2.weight(.bold))
                        .foregroundColor(AppTheme.primaryText)
                }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .center, spacing: 10) {
            VStack(alignment: .center, spacing: 4) {
                Text("Welcome, \(authViewModel.currentUser?.fullName ?? "Representative")")
                    .font(.title2.weight(.bold))
                    .foregroundColor(AppTheme.primaryText)
                    .multilineTextAlignment(.center)

                Text(FirebaseService.formatDisplayDate(Date()))
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.secondaryText)
            }

            HStack(spacing: 10) {
                if let user = authViewModel.currentUser {
                    badgePill(text: user.batch.displayName, color: AppTheme.primaryAccent)
                    badgePill(text: user.role.rawValue, color: AppTheme.secondaryAccent)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 18)
        .background(AppTheme.surface)
        .cornerRadius(18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.border, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
    }

    private func badgePill(text: String, color: Color) -> some View {
        Text(text)
            .font(.footnote.weight(.bold))
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .foregroundColor(color)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }

    private func dashboardTile(title: String, subtitle: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundColor(AppTheme.primaryText)
                .multilineTextAlignment(.leading)

            Text(subtitle)
                .font(.footnote)
                .foregroundColor(AppTheme.secondaryText)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(16)
        .background(AppTheme.surface)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.03), radius: 5, x: 0, y: 2)
    }
}
