import SwiftUI

struct GetStartedView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("Welcome").font(.largeTitle)
            Spacer()
            Button("Get started") { model.getStarted() }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("getStarted")
            if model.config.loginRequired {
                Button("I already have an account") { model.alreadyHaveAccount() }
                    .accessibilityIdentifier("haveAccount")
            }
        }
        .padding()
    }
}
