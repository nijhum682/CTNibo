import SwiftUI

struct RegularClassBookingView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = ClassBookingViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var showConfirmation = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Regular Classes")
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.primaryText)

                VStack(spacing: 14) {
                    HStack {
                        Text("Batch")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.secondaryText)
                        Spacer()
                        Text(authViewModel.currentUser?.batch.rawValue ?? "-")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(AppTheme.primaryAccent)
                    }

                    CustomTextField(
                        title: "Course Code",
                        placeholder: "",
                        text: $viewModel.courseCode,
                        autocapitalization: .characters
                    )

                    CustomTextField(
                        title: "Course Name",
                        placeholder: "",
                        text: $viewModel.courseName,
                        autocapitalization: .words
                    )

                    CustomTextField(
                        title: "Teacher Name",
                        placeholder: "",
                        text: $viewModel.teacherName,
                        autocapitalization: .words
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Semester")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.secondaryText)

                        Picker("Semester", selection: $viewModel.selectedSemester) {
                            ForEach(viewModel.semesters) { sem in
                                Text(sem.semesterName).tag(Optional(sem))
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.surfaceMuted)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border, lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Day of Week")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.secondaryText)

                        Picker("Day of Week", selection: $viewModel.selectedDay) {
                            ForEach(DayOfWeek.academicDays) { day in
                                Text(day.rawValue).tag(day)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.surfaceMuted)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border, lineWidth: 1))
                    }

                    TimeInputRow(title: "Start Time", selection: $viewModel.startTime)

                    TimeInputRow(title: "End Time", selection: $viewModel.endTime)
                }
                .padding(16)
                .background(AppTheme.surface)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border, lineWidth: 1))

                Text("Select Classroom (1 Room)")
                    .font(.headline.weight(.bold))
                    .foregroundColor(AppTheme.primaryText)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(viewModel.rooms) { room in
                        let isSelected = viewModel.selectedRoomId == room.roomId
                        let state: RoomAvailabilityState = !room.isActive ? .disabled : (isSelected ? .selected : .available)
                        RoomCard(
                            roomNumber: room.roomNumber,
                            state: state,
                            isSelected: Binding(
                                get: { viewModel.selectedRoomId == room.roomId },
                                set: { _ in
                                    if room.isActive {
                                        viewModel.selectedRoomId = room.roomId
                                    }
                                }
                            )
                        )
                    }
                }
                .padding(14)
                .background(AppTheme.surface)
                .cornerRadius(18)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.border, lineWidth: 1))

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote.weight(.medium))
                        .foregroundColor(AppTheme.danger)
                }

                CustomButton(
                    title: "Review Class Reservation",
                    systemImage: "arrow.right.circle.fill",
                    isLoading: viewModel.isLoading
                ) {
                    if viewModel.validateForm() {
                        showConfirmation = true
                    }
                }
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Regular Class Booking")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadInitialData()
        }
        .navigationDestination(isPresented: $showConfirmation) {
            RegularClassConfirmationView(viewModel: viewModel) {
                showConfirmation = false
                dismiss()
            }
        }
    }
}
