import Foundation

@MainActor
final class RoomAvailabilityViewModel: ObservableObject {
    @Published var selectedDate: Date = Date()
    @Published var startTime: Date = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date()) ?? Date()
    @Published var endTime: Date = Calendar.current.date(bySettingHour: 11, minute: 0, second: 0, of: Date()) ?? Date()
    @Published var rooms: [RoomAvailabilityItem] = Room.defaultRooms.map {
        RoomAvailabilityItem(room: $0, isAvailable: true, conflictReason: nil)
    }

    @Published var isLoading = false
    @Published var errorMessage: String?

    private let bookingService = BookingService.shared

    var combinedStartAt: Date {
        FirebaseService.combineDhakaDate(selectedDate, time: startTime)
    }

    var combinedEndAt: Date {
        FirebaseService.combineDhakaDate(selectedDate, time: endTime)
    }

    func checkAvailability() async {
        errorMessage = nil
        let start = combinedStartAt
        let end = combinedEndAt
        guard start < end else {
            errorMessage = "Start time must be earlier than end time."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            rooms = try await bookingService.checkRoomAvailability(startAt: start, endAt: end)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func state(for item: RoomAvailabilityItem) -> RoomAvailabilityState {
        if !item.room.isActive { return .disabled }
        return item.isAvailable ? .available : .booked(reason: item.conflictReason)
    }
}
