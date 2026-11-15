import Foundation
import FirebaseFirestore

enum BookingDisplayStatus: String {
    case upcoming = "Upcoming"
    case ongoing = "Ongoing"
    case completed = "Completed"
    case cancelled = "Cancelled"
}

struct CTBooking: Codable, Identifiable, Equatable {
    @DocumentID var documentId: String?
    let bookingId: String
    let bookingGroupId: String
    let batch: Batch
    let createdBy: String
    let createdByName: String?
    let createdByRole: UserRole?
    let roomIds: [String]
    let date: String
    let startAt: Date
    let endAt: Date
    let status: String // "active" or "cancelled"
    let createdAt: Date
    let cancelledAt: Date?

    var id: String { bookingId }

    func displayStatus(at now: Date = Date()) -> BookingDisplayStatus {
        if status == "cancelled" {
            return .cancelled
        }
        if now < startAt {
            return .upcoming
        }
        if now >= startAt && now < endAt {
            return .ongoing
        }
        return .completed
    }

    func canCancel(userBatch: Batch, now: Date = Date()) -> Bool {
        status == "active" && batch == userBatch && now < startAt
    }
}
