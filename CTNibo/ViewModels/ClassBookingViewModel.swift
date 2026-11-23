import Foundation

@MainActor
final class ClassBookingViewModel: ObservableObject {
    @Published var courseCode = ""
    @Published var courseName = ""
    @Published var teacherName = ""
    @Published var selectedDay: DayOfWeek = .sunday
    @Published var startTime: Date = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date()) ?? Date()
    @Published var endTime: Date = Calendar.current.date(bySettingHour: 11, minute: 30, second: 0, of: Date()) ?? Date()
    @Published var selectedRoomId: String?

    @Published var semesters: [Semester] = []
    @Published var selectedSemester: Semester?
    @Published var rooms: [Room] = Room.defaultRooms

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let bookingService = BookingService.shared

    var startTimeString: String {
        FirebaseService.formatTimeHHmm(startTime)
    }

    var endTimeString: String {
        FirebaseService.formatTimeHHmm(endTime)
    }

    func loadInitialData() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let fetchedRooms = bookingService.fetchRooms()
            async let fetchedSemesters = bookingService.fetchSelectableSemesters()
            rooms = try await fetchedRooms
            semesters = try await fetchedSemesters
            if selectedSemester == nil {
                selectedSemester = semesters.first
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func validateForm() -> Bool {
        errorMessage = nil
        guard !courseCode.trimmingCharacters(in: .whitespaces).isEmpty,
              !courseName.trimmingCharacters(in: .whitespaces).isEmpty,
              !teacherName.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please fill in course code, course name, and teacher name."
            return false
        }
        guard selectedSemester != nil else {
            errorMessage = "No active semester selected."
            return false
        }
        guard startTimeString < endTimeString else {
            errorMessage = "Start time must be earlier than end time."
            return false
        }
        guard selectedRoomId != nil else {
            errorMessage = "Please select a room for the regular class."
            return false
        }
        return true
    }

    func confirmClassBooking() async {
        guard validateForm(),
              let roomId = selectedRoomId,
              let semester = selectedSemester else {
            return
        }

        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        do {
            _ = try await bookingService.createClassBooking(
                courseCode: courseCode.trimmingCharacters(in: .whitespaces),
                courseName: courseName.trimmingCharacters(in: .whitespaces),
                teacherName: teacherName.trimmingCharacters(in: .whitespaces),
                dayOfWeek: selectedDay,
                startTime: startTimeString,
                endTime: endTimeString,
                roomId: roomId,
                semesterId: semester.semesterId
            )
            successMessage = "Regular class \(courseCode) booked for every \(selectedDay.rawValue) in \(roomId)."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
