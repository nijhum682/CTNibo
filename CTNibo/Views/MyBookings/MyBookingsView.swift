import SwiftUI

struct MyBookingsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = MyBookingsViewModel()
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            Picker("Booking Type", selection: $selectedTab) {
                Text("CT Bookings").tag(0)
                Text("Regular Classes").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(16)
            .background(AppTheme.surface)

            if viewModel.isLoading && viewModel.ctBookings.isEmpty && viewModel.classBookings.isEmpty {
                Spacer()
                ProgressView("Loading batch bookings...")
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .font(.footnote.weight(.medium))
                                .foregroundColor(AppTheme.danger)
                        }
                        if let success = viewModel.successMessage {
                            Text(success)
                                .font(.footnote.weight(.medium))
                                .foregroundColor(AppTheme.success)
                        }

                        if selectedTab == 0 {
                            if viewModel.ctBookings.isEmpty {
                                emptyState("No CT bookings found for your batch.")
                            } else {
                                ForEach(viewModel.ctBookings) { booking in
                                    NavigationLink {
                                        BookingDetailsView(
                                            myBookingsViewModel: viewModel,
                                            kind: .ct(booking)
                                        )
                                    } label: {
                                        CTBookingCard(booking: booking)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        } else {
                            if viewModel.classBookings.isEmpty {
                                emptyState("No regular class bookings found for your batch.")
                            } else {
                                ForEach(viewModel.classBookings) { booking in
                                    let semester = viewModel.semestersById[booking.semesterId]
                                    NavigationLink {
                                        BookingDetailsView(
                                            myBookingsViewModel: viewModel,
                                            kind: .regularClass(booking, semester: semester)
                                        )
                                    } label: {
                                        ClassBookingCard(booking: booking, semester: semester)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("My Bookings")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let batch = authViewModel.currentUser?.batch {
                await viewModel.loadBookings(for: batch)
            }
        }
        .refreshable {
            if let batch = authViewModel.currentUser?.batch {
                await viewModel.loadBookings(for: batch)
            }
        }
    }

    private func emptyState(_ text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.largeTitle)
                .foregroundColor(AppTheme.secondaryText)
            Text(text)
                .font(.subheadline)
                .foregroundColor(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}
