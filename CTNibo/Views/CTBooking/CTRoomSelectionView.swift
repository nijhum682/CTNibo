import SwiftUI

struct CTRoomSelectionView: View {
    @ObservedObject var viewModel: CTBookingViewModel
    let onBack: () -> Void
    let onContinue: () -> Void
    @State private var inspectedBookedItem: RoomAvailabilityItem?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Select CT Rooms")
                            .font(.title3.weight(.bold))
                            .foregroundColor(AppTheme.primaryText)

                        Text("\(FirebaseService.formatDisplayDate(viewModel.selectedDate)) • \(FirebaseService.formatDisplayTime(viewModel.combinedStartAt)) – \(FirebaseService.formatDisplayTime(viewModel.combinedEndAt))")
                            .font(.caption)
                            .foregroundColor(AppTheme.secondaryText)
                    }
                    Spacer()
                    Text("\(viewModel.selectedRoomIds.count) Selected")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .foregroundColor(AppTheme.primaryAccent)
                        .background(AppTheme.primaryAccent.opacity(0.12))
                        .clipShape(Capsule())
                }

                RoomLegendView()
                    .padding(.vertical, 4)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(viewModel.roomAvailability) { item in
                        RoomCard(
                            roomNumber: item.room.roomNumber,
                            state: viewModel.roomState(for: item),
                            isSelected: Binding(
                                get: { viewModel.selectedRoomIds.contains(item.room.roomId) },
                                set: { _ in viewModel.toggleRoomSelection(item) }
                            ),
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

                if !viewModel.selectedRoomNumbersSorted.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Booking Summary")
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.secondaryText)
                        Text("Selected Rooms: \(viewModel.selectedRoomNumbersSorted.joined(separator: ", "))")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.primaryText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(AppTheme.surface)
                    .cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border, lineWidth: 1))
                }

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

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote.weight(.medium))
                        .foregroundColor(AppTheme.danger)
                }

                HStack(spacing: 12) {
                    CustomButton(title: "Back", style: .secondary, action: onBack)
                    CustomButton(
                        title: "Continue",
                        systemImage: "arrow.right",
                        isDisabled: viewModel.selectedRoomIds.isEmpty,
                        action: onContinue
                    )
                }
            }
            .padding(20)
        }
    }
}
