import SwiftUI

struct TimeInputRow: View {
    let title: String
    @Binding var selection: Date

    @State private var timeText: String = ""
    @State private var isPM: Bool = false
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(AppTheme.primaryText)

            Spacer()

            HStack(spacing: 8) {
                TextField("12:00", text: $timeText)
                    .keyboardType(.numbersAndPunctuation)
                    .multilineTextAlignment(.center)
                    .monospacedDigit()
                    .focused($isFocused)
                    .frame(width: 74)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 7)
                    .background(AppTheme.surfaceMuted)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isFocused ? AppTheme.primaryAccent : AppTheme.border, lineWidth: 1)
                    )
                    .onChange(of: timeText) { newValue in
                        handleTimeTextChange(newValue)
                    }
                    .onSubmit {
                        syncFromSelection()
                    }
                    .onChange(of: isFocused) { focused in
                        if !focused {
                            syncFromSelection()
                        }
                    }

                Picker("", selection: $isPM) {
                    Text("AM").tag(false)
                    Text("PM").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 96)
                .onChange(of: isPM) { _ in
                    applyParsedOrCurrentTime()
                }
            }
        }
        .onAppear {
            syncFromSelection()
        }
    }

    private func syncFromSelection() {
        let components = Calendar.current.dateComponents([.hour, .minute], from: selection)
        let hour24 = components.hour ?? 12
        let minute = components.minute ?? 0
        isPM = hour24 >= 12
        let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
        timeText = String(format: "%02d:%02d", hour12, minute)
    }

    private func handleTimeTextChange(_ newValue: String) {
        let filtered = newValue.filter { $0.isNumber || $0 == ":" }
        if filtered != newValue {
            timeText = filtered
            return
        }

        // Auto-insert ":" when user types 4 consecutive digits like "1200"
        if !filtered.contains(":"), filtered.count == 4 {
            let formatted = "\(filtered.prefix(2)):\(filtered.suffix(2))"
            timeText = formatted
            return
        }

        if filtered.count > 5 {
            timeText = String(filtered.prefix(5))
            return
        }

        if let (hour12, minute) = parseTime(filtered) {
            updateSelection(hour12: hour12, minute: minute)
        }
    }

    private func applyParsedOrCurrentTime() {
        if let (hour12, minute) = parseTime(timeText) {
            updateSelection(hour12: hour12, minute: minute)
        } else {
            let components = Calendar.current.dateComponents([.hour, .minute], from: selection)
            let hour24 = components.hour ?? 12
            let minute = components.minute ?? 0
            let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
            updateSelection(hour12: hour12, minute: minute)
        }
    }

    private func parseTime(_ text: String) -> (Int, Int)? {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2,
              parts[1].count == 2,
              let hour12 = Int(parts[0]),
              let minute = Int(parts[1]),
              (1...12).contains(hour12),
              (0...59).contains(minute) else {
            return nil
        }
        return (hour12, minute)
    }

    private func updateSelection(hour12: Int, minute: Int) {
        let hour24: Int
        if isPM {
            hour24 = hour12 == 12 ? 12 : hour12 + 12
        } else {
            hour24 = hour12 == 12 ? 0 : hour12
        }
        if let updated = Calendar.current.date(bySettingHour: hour24, minute: minute, second: 0, of: selection) {
            selection = updated
        }
    }
}
