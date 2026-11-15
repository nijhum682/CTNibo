import Foundation
import FirebaseFirestore

struct Semester: Codable, Identifiable, Equatable, Hashable {
    @DocumentID var documentId: String?
    let semesterId: String
    let semesterName: String
    let startDate: Date
    let endDate: Date
    let isActive: Bool

    var id: String { semesterId }
}
