import SwiftUI

struct RegularClassConfirmationView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: ClassBookingViewModel
    @Environment(\.dismiss) private var dismiss
    var onDone: (() -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Confirm Regular Class")
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.primaryText)

                VStack(spacing: 12) {
                    row("Batch", authViewModel.currentUser?.batch.rawValue ?? "-")
                    Divider()
                    row("Course Code", viewModel.courseCode)
                    Divider()
                    row("Course Name", viewModel.courseName)
                    Divider()
                    row("Teacher", viewModel.teacherName)
                    Divider()
                    row("Semester", viewModel.selectedSemester?.semesterName ?? "-")
                    Divider()
                    row("Weekly Day", "Every \(viewModel.selectedDay.rawValue)")
                    Divider()
                    row("Time", "\(FirebaseService.formatDisplayTime(viewModel.startTime)) – \(FirebaseService.formatDisplayTime(viewModel.endTime))")
                    Divider()
                    row("Room", viewModel.selectedRoomId ?? "-")
                }
                .padding(18)
                .background(AppTheme.surface)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, lineWidth: 1))

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote.weight(.medium))
                        .foregroundColor(AppTheme.danger)
                }

                if let success = viewModel.successMessage {
                    Label(success, systemImage: "checkmark.seal.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.success)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(AppTheme.success.opacity(0.08))
                        .cornerRadius(14)
                }
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Group {
                if viewModel.successMessage != nil {
                    CustomButton(title: "Done", systemImage: "checkmark.circle.fill") {
                        if let onDone {
                            onDone()
                        } else {
                            dismiss()
                        }
                    }
                } else {
                    CustomButton(
                        title: "Confirm Class Booking",
                        systemImage: "checkmark.circle.fill",
                        isLoading: viewModel.isLoading
                    ) {
                        Task {
                            await viewModel.confirmClassBooking()
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(AppTheme.background)
        }
        .navigationTitle("Class Confirmation")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(AppTheme.secondaryText)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundColor(AppTheme.primaryText)
                .multilineTextAlignment(.trailing)
        }
    }
}
