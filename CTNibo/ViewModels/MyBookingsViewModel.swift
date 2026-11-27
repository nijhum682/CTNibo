import Foundation

@MainActor
final class MyBookingsViewModel: ObservableObject {
    @Published var ctBookings: [CTBooking] = []
    @Published var classBookings: [ClassBooking] = []
    @Published var semestersById: [String: Semester] = [:]

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let bookingService = BookingService.shared

    func loadBookings(for batch: Batch) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let cts = bookingService.fetchBatchCTBookings(batch: batch)
            async let classes = bookingService.fetchBatchClassBookings(batch: batch)
            async let semesters = bookingService.fetchActiveSemesters()

            ctBookings = try await cts
            classBookings = try await classes
            let semList = try await semesters
            semestersById = Dictionary(uniqueKeysWithValues: semList.map { ($0.semesterId, $0) })
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func cancelCTBooking(_ booking: CTBooking, userBatch: Batch) async {
        errorMessage = nil
        successMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await bookingService.cancelCTBooking(bookingId: booking.bookingId)
            successMessage = "CT booking cancelled and rooms released."
            await loadBookings(for: userBatch)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func cancelClassBooking(_ booking: ClassBooking, userBatch: Batch) async {
        errorMessage = nil
        successMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await bookingService.cancelClassBooking(bookingId: booking.bookingId)
            successMessage = "Regular class reservation cancelled."
            await loadBookings(for: userBatch)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
