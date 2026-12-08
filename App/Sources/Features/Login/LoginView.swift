import SwiftUI

struct LoginView: View {
    @Environment(AppModel.self) private var model
    @State private var action = ActionRunner()

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("Sign in").font(.largeTitle)
            Spacer()
            Button("Continue with Apple") {
                action.run { try await model.signIn(with: .apple) }
            }
            .accessibilityIdentifier("signInApple")
            Button("Continue with Google") {
                action.run { try await model.signIn(with: .google) }
            }
            .accessibilityIdentifier("signInGoogle")
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .padding()
        .actionState(action)
    }
}
