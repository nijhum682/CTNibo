import SwiftUI

struct CTDateTimeSelectionView: View {
    @ObservedObject var viewModel: CTBookingViewModel
    let onNext: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Select CT Date & Time")
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.primaryText)

                VStack(spacing: 14) {
                    DatePicker(
                        "CT Date",
                        selection: $viewModel.selectedDate,
                        in: Date()...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .tint(AppTheme.primaryAccent)

                    Divider()

                    TimeInputRow(title: "Start Time", selection: $viewModel.startTime)

                    TimeInputRow(title: "End Time", selection: $viewModel.endTime)
                }
                .padding(16)
                .background(AppTheme.surface)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, lineWidth: 1))

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote.weight(.medium))
                        .foregroundColor(AppTheme.danger)
                }

                CustomButton(
                    title: "Check Room Availability",
                    systemImage: "magnifyingglass",
                    isLoading: viewModel.isLoading,
                    action: onNext
                )
            }
            .padding(20)
        }
    }
}
