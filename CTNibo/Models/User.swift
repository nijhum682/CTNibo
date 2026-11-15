import Foundation
import FirebaseFirestore

enum Batch: String, CaseIterable, Codable, Identifiable {
    case batch2k22 = "2k22"
    case batch2k23 = "2k23"
    case batch2k24 = "2k24"
    case batch2k25 = "2k25"

    var id: String { rawValue }
    var displayName: String { "CSE \(rawValue)" }
}

enum UserRole: String, CaseIterable, Codable, Identifiable {
    case cr = "CR"
    case acr = "ACR"

    var id: String { rawValue }
    var fullTitle: String {
        switch self {
        case .cr: return "Class Representative (CR)"
        case .acr: return "Assistant Class Representative (ACR)"
        }
    }
}

struct AppUser: Codable, Identifiable, Equatable {
    @DocumentID var documentId: String?
    let uid: String
    var fullName: String
    let username: String
    let rollNumber: String
    let email: String
    let role: UserRole
    let batch: Batch
    let createdAt: Date

    var id: String { uid }
}
