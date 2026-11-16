import SwiftUI

struct StatusBadge: View {
    let status: BookingDisplayStatus

    private var color: Color {
        switch status {
        case .upcoming: return AppTheme.primaryAccent
        case .ongoing: return AppTheme.secondaryAccent
        case .completed: return AppTheme.secondaryText
        case .cancelled: return AppTheme.danger
        }
    }

    var body: some View {
        Text(status.rawValue)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .foregroundColor(color)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}

struct CTBookingCard: View {
    let booking: CTBooking

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("CT Booking", systemImage: "doc.text.fill")
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.primaryAccent)
                Spacer()
                StatusBadge(status: booking.displayStatus())
            }

            Text(booking.roomIds.joined(separator: ", "))
                .font(.headline.weight(.bold))
                .foregroundColor(AppTheme.primaryText)

            HStack(spacing: 14) {
                Label(booking.date, systemImage: "calendar")
                Label(
                    "\(FirebaseService.formatDisplayTime(booking.startAt)) – \(FirebaseService.formatDisplayTime(booking.endAt))",
                    systemImage: "clock"
                )
            }
            .font(.caption)
            .foregroundColor(AppTheme.secondaryText)

            HStack {
                Text("Batch: \(booking.batch.rawValue)")
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(AppTheme.secondaryText)
                Spacer()
                if let name = booking.createdByName {
                    Text("By \(name) (\(booking.createdByRole?.rawValue ?? "CR"))")
                        .font(.caption2)
                        .foregroundColor(AppTheme.secondaryText)
                }
            }
        }
        .padding(14)
        .background(AppTheme.surface)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
    }
}

struct ClassBookingCard: View {
    let booking: ClassBooking
    let semester: Semester?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(booking.courseCode)
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.secondaryAccent)
                Spacer()
                StatusBadge(status: booking.displayStatus(semester: semester))
            }

            Text(booking.courseName)
                .font(.headline.weight(.bold))
                .foregroundColor(AppTheme.primaryText)

            HStack(spacing: 14) {
                Label(booking.roomId, systemImage: "door.left.hand.open")
                Label("Every \(booking.dayOfWeek.rawValue)", systemImage: "repeat")
                Label("\(booking.startTime)–\(booking.endTime)", systemImage: "clock")
            }
            .font(.caption)
            .foregroundColor(AppTheme.secondaryText)

            HStack {
                Text("Teacher: \(booking.teacherName)")
                    .font(.caption2.weight(.medium))
                    .foregroundColor(AppTheme.secondaryText)
                Spacer()
                Text("Batch \(booking.batch.rawValue)")
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(AppTheme.secondaryText)
            }
        }
        .padding(14)
        .background(AppTheme.surface)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
    }
}
