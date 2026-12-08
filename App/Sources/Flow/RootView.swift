import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(AppLanguage.key) private var language = ""

    var body: some View {
        screen
            .environment(\.locale, AppLanguage.locale(for: language))
            // Rebuilds the screens: navigation titles and tabs do not always refresh on their own.
            .id(language)
            // After .id, so that it survives the rebuild.
            .onChange(of: language) { _, choice in
                Task { await model.applyLanguage(choice) }
            }
    }

    @ViewBuilder private var screen: some View {
        switch model.route {
        case .launching: ProgressView()
        case .getStarted: GetStartedView()
        case .onboarding: OnboardingView()
        case .paywall: PaywallView(canClose: model.config.paywallMode != .hard) {
            await model.dismissPaywall()
        }
        case .login: LoginView()
        case .main: MainView()
        case .updateRequired: UpdateRequiredView()
        }
    }
}
