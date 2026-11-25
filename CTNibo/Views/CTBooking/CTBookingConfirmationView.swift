import SwiftUI

struct CTBookingConfirmationView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: CTBookingViewModel
    @Environment(\.dismiss) private var dismiss
    let onBack: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Confirm CT Booking")
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.primaryText)

                VStack(spacing: 14) {
                    summaryRow(label: "Date", value: FirebaseService.formatDisplayDate(viewModel.selectedDate))
                    Divider()
                    summaryRow(label: "Start Time", value: FirebaseService.formatDisplayTime(viewModel.combinedStartAt))
                    Divider()
                    summaryRow(label: "End Time", value: FirebaseService.formatDisplayTime(viewModel.combinedEndAt))
                    Divider()
                    summaryRow(label: "Selected Rooms", value: viewModel.selectedRoomNumbersSorted.joined(separator: ", "))
                    Divider()
                    summaryRow(label: "Total Selected Rooms", value: "\(viewModel.selectedRoomIds.count)")
                    Divider()
                    summaryRow(label: "Batch", value: authViewModel.currentUser?.batch.rawValue ?? "-")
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
        .safeAreaInset(edge: .bottom) {
            Group {
                if viewModel.successMessage != nil {
                    CustomButton(title: "Done", systemImage: "checkmark.circle.fill") {
                        dismiss()
                    }
                } else {
                    HStack(spacing: 12) {
                        CustomButton(title: "Back", style: .secondary, action: onBack)
                        CustomButton(
                            title: "Confirm Booking",
                            systemImage: "checkmark.circle.fill",
                            isLoading: viewModel.isLoading
                        ) {
                            Task {
                                await viewModel.confirmBooking()
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(AppTheme.background)
        }
    }

    private func summaryRow(label: String, value: String) -> some View {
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
