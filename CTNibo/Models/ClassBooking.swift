import Foundation
import FirebaseFirestore

enum DayOfWeek: String, CaseIterable, Codable, Identifiable {
    case sunday = "Sunday"
    case monday = "Monday"
    case tuesday = "Tuesday"
    case wednesday = "Wednesday"
    case thursday = "Thursday"
    case friday = "Friday"
    case saturday = "Saturday"

    var id: String { rawValue }

    /// KUET regular academic week days (Sunday–Thursday)
    static let academicDays: [DayOfWeek] = [
        .sunday, .monday, .tuesday, .wednesday, .thursday
    ]
}

struct ClassBooking: Codable, Identifiable, Equatable {
    @DocumentID var documentId: String?
    let bookingId: String
    let batch: Batch
    let createdBy: String
    let createdByName: String?
    let createdByRole: UserRole?
    let courseCode: String
    let courseName: String
    let teacherName: String
    let dayOfWeek: DayOfWeek
    let startTime: String // "HH:mm"
    let endTime: String   // "HH:mm"
    let roomId: String
    let semesterId: String
    let status: String // "active" or "cancelled"
    let createdAt: Date
    let cancelledAt: Date?

    var id: String { bookingId }

    func displayStatus(semester: Semester?, now: Date = Date()) -> BookingDisplayStatus {
        if status == "cancelled" {
            return .cancelled
        }
        if let semester, now > semester.endDate {
            return .completed
        }
        if let semester, now < semester.startDate {
            return .upcoming
        }
        return .ongoing
    }

    func canCancel(userBatch: Batch) -> Bool {
        status == "active" && batch == userBatch
    }
}
