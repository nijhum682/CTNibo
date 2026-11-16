import SwiftUI

/// Transport-ticket-style interactive room card used in the 3x3 grid.
struct RoomCard: View {
    let roomNumber: String
    let state: RoomAvailabilityState
    @Binding var isSelected: Bool
    var isInteractive: Bool = true
    var onTap: () -> Void = {}
    var onBookedTap: (() -> Void)? = nil

    var body: some View {
        Button {
            if case .booked = state {
                onBookedTap?()
            } else if isInteractive {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                    isSelected.toggle()
                    onTap()
                }
            }
        } label: {
            VStack(spacing: 6) {
                HStack {
                    Circle()
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 6, height: 6)
                    Spacer()
                    Image(systemName: iconName)
                        .font(.caption.weight(.bold))
                        .foregroundColor(state.textColor.opacity(0.95))
                }

                Text(roomNumber)
                    .font(.headline.weight(.bold))
                    .foregroundColor(state.textColor)

                Rectangle()
                    .fill(state.textColor.opacity(0.28))
                    .frame(height: 1)
                    .padding(.horizontal, 4)

                Text(state.statusLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(state.textColor.opacity(0.92))
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 88)
            .background(state.cardColor)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(state == .selected ? Color.white.opacity(0.6) : Color.clear, lineWidth: 2)
            )
            .shadow(color: state.cardColor.opacity(0.24), radius: 5, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .disabled(isDisabledOnly || (!isInteractive && !isBookedWithTap))
    }

    private var isDisabledOnly: Bool {
        if case .disabled = state { return true }
        return false
    }

    private var isBookedWithTap: Bool {
        if case .booked = state { return onBookedTap != nil }
        return false
    }

    private var iconName: String {
        switch state {
        case .available: return "checkmark.circle"
        case .booked: return "xmark.circle.fill"
        case .selected: return "checkmark.circle.fill"
        case .disabled: return "nosign"
        }
    }
}

struct RoomLegendView: View {
    var body: some View {
        HStack(spacing: 14) {
            legendItem(color: RoomAvailabilityState.available.cardColor, label: "Available")
            legendItem(color: RoomAvailabilityState.selected.cardColor, label: "Selected")
            legendItem(color: RoomAvailabilityState.booked(reason: nil).cardColor, label: "Booked")
        }
        .font(.caption2.weight(.medium))
        .foregroundColor(AppTheme.secondaryText)
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 10, height: 10)
            Text(label)
        }
    }
}
