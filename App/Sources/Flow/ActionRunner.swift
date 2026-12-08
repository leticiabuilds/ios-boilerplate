import SwiftUI

/// Runs an async action started by the user and keeps its busy and error state.
@MainActor
@Observable
final class ActionRunner {
    private(set) var isBusy = false
    var hasError = false

    func run(_ action: @escaping () async throws -> Void) {
        guard !isBusy else { return }
        isBusy = true
        Task {
            do {
                try await action()
            } catch is CancellationError {
                // The user cancelled; nothing to report.
            } catch {
                hasError = true
            }
            isBusy = false
        }
    }
}

extension View {
    func actionState(_ runner: ActionRunner) -> some View {
        @Bindable var runner = runner
        return disabled(runner.isBusy)
            .alert("Something went wrong", isPresented: $runner.hasError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Check your connection and try again.")
            }
    }
}
