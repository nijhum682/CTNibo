import SwiftUI

struct BookingDetailsView: View {
    enum BookingKind {
        case ct(CTBooking)
        case regularClass(ClassBooking, semester: Semester?)
    }

    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var myBookingsViewModel: MyBookingsViewModel
    @Environment(\.dismiss) private var dismiss

    let kind: BookingKind
    @State private var showCancelConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                switch kind {
                case .ct(let booking):
                    ctDetails(booking)
                case .regularClass(let booking, let semester):
                    classDetails(booking, semester: semester)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Booking Details")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Cancel this booking?",
            isPresented: $showCancelConfirm,
            titleVisibility: .visible
        ) {
            Button("Cancel Booking", role: .destructive) {
                Task {
                    guard let batch = authViewModel.currentUser?.batch else { return }
                    switch kind {
                    case .ct(let booking):
                        await myBookingsViewModel.cancelCTBooking(booking, userBatch: batch)
                    case .regularClass(let booking, _):
                        await myBookingsViewModel.cancelClassBooking(booking, userBatch: batch)
                    }
                    if myBookingsViewModel.errorMessage == nil {
                        dismiss()
                    }
                }
            }
            Button("Keep Booking", role: .cancel) {}
        }
    }

    @ViewBuilder
    private func ctDetails(_ booking: CTBooking) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("CT Room Reservation")
                    .font(.headline.weight(.bold))
                Spacer()
                StatusBadge(status: booking.displayStatus())
            }
            Divider()
            detailRow("Booking Group ID", booking.bookingGroupId)
            detailRow("Rooms", booking.roomIds.joined(separator: ", "))
            detailRow("Date", booking.date)
            detailRow("Time", "\(FirebaseService.formatDisplayTime(booking.startAt)) – \(FirebaseService.formatDisplayTime(booking.endAt))")
            detailRow("Batch", booking.batch.rawValue)
            detailRow("Booked By", "\(booking.createdByName ?? "Representative") (\(booking.createdByRole?.rawValue ?? "CR"))")
        }
        .padding(18)
        .background(AppTheme.surface)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, lineWidth: 1))

        if let user = authViewModel.currentUser,
           booking.canCancel(userBatch: user.batch) {
            CustomButton(
                title: "Cancel CT Booking",
                systemImage: "xmark.circle.fill",
                isLoading: myBookingsViewModel.isLoading,
                style: .danger
            ) {
                showCancelConfirm = true
            }
        }
    }

    @ViewBuilder
    private func classDetails(_ booking: ClassBooking, semester: Semester?) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text(booking.courseCode)
                    .font(.headline.weight(.bold))
                Spacer()
                StatusBadge(status: booking.displayStatus(semester: semester))
            }
            Divider()
            detailRow("Course Name", booking.courseName)
            detailRow("Teacher", booking.teacherName)
            detailRow("Room", booking.roomId)
            detailRow("Day", "Every \(booking.dayOfWeek.rawValue)")
            detailRow("Time", "\(booking.startTime) – \(booking.endTime)")
            detailRow("Semester", semester?.semesterName ?? booking.semesterId)
            detailRow("Batch", booking.batch.rawValue)
            detailRow("Booked By", "\(booking.createdByName ?? "Representative") (\(booking.createdByRole?.rawValue ?? "CR"))")
        }
        .padding(18)
        .background(AppTheme.surface)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, lineWidth: 1))

        if let user = authViewModel.currentUser,
           booking.canCancel(userBatch: user.batch) {
            CustomButton(
                title: "Cancel Regular Class",
                systemImage: "xmark.circle.fill",
                isLoading: myBookingsViewModel.isLoading,
                style: .danger
            ) {
                showCancelConfirm = true
            }
        }
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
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
