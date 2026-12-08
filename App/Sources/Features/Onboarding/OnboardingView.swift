import SwiftUI

/// Placeholder. Each app writes its own onboarding and calls completeOnboarding().
struct OnboardingView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack {
            Spacer()
            Text("Your onboarding goes here").font(.title)
            Spacer()
            Button("Continue") {
                Task { await model.completeOnboarding() }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("onboardingContinue")
        }
        .padding()
    }
}
