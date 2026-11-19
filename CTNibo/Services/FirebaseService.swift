import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirebaseService {
    static let shared = FirebaseService()

    let auth: Auth
    let db: Firestore

    /// Asia/Dhaka (UTC+6) timezone used consistently across all bookings.
    static let dhakaTimeZone = TimeZone(identifier: "Asia/Dhaka") ?? TimeZone(secondsFromGMT: 6 * 3600)!

    private init() {
        self.auth = Auth.auth()
        self.db = Firestore.firestore()
    }

    static func dhakaCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dhakaTimeZone
        return calendar
    }

    static func combineDhakaDate(_ date: Date, time: Date) -> Date {
        let cal = dhakaCalendar()
        let dateComps = cal.dateComponents([.year, .month, .day], from: date)
        let timeComps = cal.dateComponents([.hour, .minute], from: time)
        var combined = DateComponents()
        combined.timeZone = dhakaTimeZone
        combined.year = dateComps.year
        combined.month = dateComps.month
        combined.day = dateComps.day
        combined.hour = timeComps.hour
        combined.minute = timeComps.minute
        combined.second = 0
        return cal.date(from: combined) ?? date
    }

    static func formatTimeHHmm(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = dhakaTimeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    static func formatDateYYYYMMdd(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = dhakaTimeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func formatDisplayTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = dhakaTimeZone
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }

    static func formatDisplayDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = dhakaTimeZone
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    static func dhakaDayOfWeek(_ date: Date) -> DayOfWeek {
        let weekday = dhakaCalendar().component(.weekday, from: date)
        switch weekday {
        case 1: return .sunday
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        case 7: return .saturday
        default: return .sunday
        }
    }

    static func dhakaMinutesSinceMidnight(_ date: Date) -> Int {
        let comps = dhakaCalendar().dateComponents([.hour, .minute], from: date)
        return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    }

    static func parseTimeToMinutes(_ timeString: String) -> Int? {
        let parts = timeString.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":")
        guard parts.count == 2,
              let hours = Int(parts[0]),
              let minutes = Int(parts[1]),
              (0...23).contains(hours),
              (0...59).contains(minutes) else {
            return nil
        }
        return hours * 60 + minutes
    }
}
