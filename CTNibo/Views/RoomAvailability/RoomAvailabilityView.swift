import SwiftUI

struct RoomAvailabilityView: View {
    @StateObject private var viewModel = RoomAvailabilityViewModel()
    @State private var inspectedBookedItem: RoomAvailabilityItem?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 12) {
                    DatePicker("Date", selection: $viewModel.selectedDate, displayedComponents: .date)
                        .tint(AppTheme.primaryAccent)
                    TimeInputRow(title: "Start Time", selection: $viewModel.startTime)
                    TimeInputRow(title: "End Time", selection: $viewModel.endTime)

                    CustomButton(
                        title: "Check Availability",
                        systemImage: "magnifyingglass",
                        isLoading: viewModel.isLoading
                    ) {
                        Task {
                            await viewModel.checkAvailability()
                        }
                    }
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

                RoomLegendView()

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(viewModel.rooms) { item in
                        RoomCard(
                            roomNumber: item.room.roomNumber,
                            state: viewModel.state(for: item),
                            isSelected: .constant(false),
                            isInteractive: false,
                            onBookedTap: {
                                inspectedBookedItem = item
                            }
                        )
                    }
                }
                .padding(14)
                .background(AppTheme.surface)
                .cornerRadius(18)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.border, lineWidth: 1))

                if let bookedItem = inspectedBookedItem {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Booked Room Details")
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.secondaryText)

                        HStack {
                            Text("Room No")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.secondaryText)
                            Spacer()
                            Text(bookedItem.room.roomNumber)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(AppTheme.primaryText)
                        }

                        HStack {
                            Text("Booked Time")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.secondaryText)
                            Spacer()
                            Text(bookedItem.bookedDetail?.timeRange ?? "Booked for selected slot")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(AppTheme.primaryText)
                        }

                        HStack {
                            Text("Booked Batch")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.secondaryText)
                            Spacer()
                            Text(bookedItem.bookedDetail?.batch ?? "-")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(AppTheme.primaryAccent)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(AppTheme.surface)
                    .cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border, lineWidth: 1))
                }
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Room Availability")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.checkAvailability()
        }
    }
}
