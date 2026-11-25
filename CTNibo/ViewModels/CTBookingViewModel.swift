import Foundation

@MainActor
final class CTBookingViewModel: ObservableObject {
    @Published var selectedDate: Date = Date()
    @Published var startTime: Date = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date()) ?? Date()
    @Published var endTime: Date = Calendar.current.date(bySettingHour: 11, minute: 0, second: 0, of: Date()) ?? Date()

    @Published var roomAvailability: [RoomAvailabilityItem] = Room.defaultRooms.map {
        RoomAvailabilityItem(room: $0, isAvailable: true, conflictReason: nil)
    }
    @Published var selectedRoomIds: Set<String> = []

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let bookingService = BookingService.shared

    var combinedStartAt: Date {
        FirebaseService.combineDhakaDate(selectedDate, time: startTime)
    }

    var combinedEndAt: Date {
        FirebaseService.combineDhakaDate(selectedDate, time: endTime)
    }

    var selectedRoomNumbersSorted: [String] {
        Room.allSupportedRoomNumbers.filter { selectedRoomIds.contains($0) }
    }

    func validateDateTimeSelection() -> Bool {
        errorMessage = nil
        let start = combinedStartAt
        let end = combinedEndAt
        if start >= end {
            errorMessage = "Start time must be earlier than end time."
            return false
        }
        if start < Date() {
            errorMessage = "Cannot book a CT room in the past."
            return false
        }
        return true
    }

    func fetchAvailability() async {
        guard validateDateTimeSelection() else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let items = try await bookingService.checkRoomAvailability(
                startAt: combinedStartAt,
                endAt: combinedEndAt
            )
            roomAvailability = items
            // Remove any previously selected rooms that are no longer available
            let availableIds = Set(items.filter { $0.room.isActive && $0.isAvailable }.map(\.room.roomId))
            selectedRoomIds = selectedRoomIds.intersection(availableIds)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleRoomSelection(_ item: RoomAvailabilityItem) {
        guard item.room.isActive, item.isAvailable else { return }
        if selectedRoomIds.contains(item.room.roomId) {
            selectedRoomIds.remove(item.room.roomId)
        } else {
            selectedRoomIds.insert(item.room.roomId)
        }
    }

    func roomState(for item: RoomAvailabilityItem) -> RoomAvailabilityState {
        if !item.room.isActive {
            return .disabled
        }
        if !item.isAvailable {
            return .booked(reason: item.conflictReason)
        }
        if selectedRoomIds.contains(item.room.roomId) {
            return .selected
        }
        return .available
    }

    func confirmBooking() async {
        guard validateDateTimeSelection() else { return }
        guard !selectedRoomIds.isEmpty else {
            errorMessage = "Please select at least one available room."
            return
        }

        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        do {
            _ = try await bookingService.createCTBooking(
                roomIds: selectedRoomNumbersSorted,
                startAt: combinedStartAt,
                endAt: combinedEndAt
            )
            successMessage = "CT booking confirmed for \(selectedRoomNumbersSorted.joined(separator: ", "))."
            selectedRoomIds.removeAll()
        } catch {
            errorMessage = error.localizedDescription
            await fetchAvailability()
        }
    }
}
