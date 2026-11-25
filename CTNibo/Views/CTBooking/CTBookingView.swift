import SwiftUI

/// Parent CT Room Booking view that owns the ViewModel via `@StateObject`
/// to prevent the `@ObservedObject` data reset problem during child navigation.
struct CTBookingView: View {
    @StateObject private var viewModel = CTBookingViewModel()
    @State private var stepIndex = 0

    var body: some View {
        Group {
            switch stepIndex {
                case 0:
                    CTDateTimeSelectionView(viewModel: viewModel) {
                        Task {
                            await viewModel.fetchAvailability()
                            if viewModel.errorMessage == nil {
                                withAnimation { stepIndex = 1 }
                            }
                        }
                    }
                case 1:
                    CTRoomSelectionView(
                        viewModel: viewModel,
                        onBack: { withAnimation { stepIndex = 0 } },
                        onContinue: { withAnimation { stepIndex = 2 } }
                    )
                default:
                    CTBookingConfirmationView(
                        viewModel: viewModel,
                        onBack: { withAnimation { stepIndex = 1 } }
                    )
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("CT Room Booking")
        .navigationBarTitleDisplayMode(.inline)
    }
}
