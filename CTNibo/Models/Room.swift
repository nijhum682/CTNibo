import Foundation
import SwiftUI

enum RoomAvailabilityState: Equatable {
    case available
    case booked(reason: String?)
    case selected
    case disabled

    var statusLabel: String {
        switch self {
        case .available: return "Available"
        case .booked: return "Booked"
        case .selected: return "Selected"
        case .disabled: return "Inactive"
        }
    }

    var cardColor: Color {
        switch self {
        case .available:
            return Color(red: 0.13, green: 0.65, blue: 0.36) // Green
        case .booked:
            return Color(red: 0.20, green: 0.22, blue: 0.25) // Dark grey/black
        case .selected:
            return Color(red: 0.14, green: 0.38, blue: 0.85) // Blue
        case .disabled:
            return Color(red: 0.82, green: 0.84, blue: 0.87) // Light grey
        }
    }

    var textColor: Color {
        switch self {
        case .disabled:
            return Color(red: 0.42, green: 0.45, blue: 0.50)
        default:
            return .white
        }
    }
}

struct Room: Codable, Identifiable, Equatable, Hashable {
    let roomId: String
    let roomNumber: String
    let isActive: Bool

    var id: String { roomId }

    /// Exact 9 supported KUET CSE rooms in 3x3 grid order.
    static let allSupportedRoomNumbers: [String] = [
        "B-101", "B-102", "B-105",
        "B-306", "B-505", "B-501",
        "B-502", "D-401", "D-402"
    ]

    static let defaultRooms: [Room] = allSupportedRoomNumbers.map {
        Room(roomId: $0, roomNumber: $0, isActive: true)
    }
}

struct BookedRoomDetail: Equatable {
    let type: String
    let batch: String
    let title: String
    let timeRange: String
}

struct RoomAvailabilityItem: Identifiable, Equatable {
    let room: Room
    let isAvailable: Bool
    let conflictReason: String?
    var bookedDetail: BookedRoomDetail? = nil

    var id: String { room.id }
}
