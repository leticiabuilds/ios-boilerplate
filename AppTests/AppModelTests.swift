import Foundation
import Testing
@testable import App

@MainActor
struct AppModelTests {
    private let defaults: UserDefaults
    private let suiteName = "AppModelTests.\(UUID().uuidString)"

    init() {
        defaults = UserDefaults(suiteName: suiteName)!
    }

    private func model(
        _ mode: PaywallMode = .dismissible,
        loginRequired: Bool = true,
        services: Services = .demo(),
        version: String = "1.0"
    ) throws -> AppModel {
        var info = configFixture
        info["AppPaywallMode"] = mode.rawValue
        info["AppLoginRequired"] = String(loginRequired)
        let config = try AppConfig(info: info)
        return AppModel(config: config, services: services, defaults: defaults, version: version)
    }

    @Test func newUserGoesThroughTheWholeFlow() async throws {
        let model = try model()
        await model.start()
        #expect(model.route == .getStarted)
        model.getStarted()
        #expect(model.route == .onboarding)
        await model.completeOnboarding()
        #expect(model.route == .paywall)
        await model.dismissPaywall()
        #expect(model.route == .login)
        try await model.signIn(with: .apple)
        #expect(model.route == .main)
    }

    @Test func existingAccountSkipsOnboardingAndPaywall() async throws {
        let model = try model()
        await model.start()
        model.alreadyHaveAccount()
        #expect(model.route == .login)
        try await model.signIn(with: .google)
        #expect(model.route == .main)
    }

    @Test func hardPaywallCannotBeClosed() async throws {
        let model = try model(.hard)
        await model.start()
        await model.completeOnboarding()
        await model.dismissPaywall()
        #expect(model.route == .paywall)
        let plan = try #require(await model.services.subscriptions.plans().first)
        try await model.purchase(plan)
        #expect(model.route == .login)
    }

    @Test func hardPaywallAlsoAppliesAfterSignIn() async throws {
        let model = try model(.hard)
        await model.start()
        model.alreadyHaveAccount()
        try await model.signIn(with: .apple)
        #expect(model.route == .paywall)
    }

    @Test func freemiumSkipsPaywall() async throws {
        let model = try model(.freemium)
        await model.start()
        await model.completeOnboarding()
        #expect(model.route == .login)
    }

    @Test func subscriberSkipsPaywall() async throws {
        let services = Services.demo()
        let plan = try #require(await services.subscriptions.plans().first)
        _ = try await services.subscriptions.purchase(plan)
        let model = try model(services: services)
        await model.start()
        await model.completeOnboarding()
        #expect(model.route == .login)
    }

    @Test func withoutLoginUsesAnAnonymousSession() async throws {
        let model = try model(loginRequired: false)
        await model.start()
        await model.completeOnboarding()
        await model.dismissPaywall()
        #expect(model.route == .main)
        #expect(model.user != nil)
    }

    @Test func signedInUserOpensInMain() async throws {
        let services = Services.demo()
        _ = try await services.auth.signIn(with: .apple)
        let model = try model(services: services)
        await model.start()
        #expect(model.route == .main)
    }

    @Test func signOutAndDeleteReturnToTheStart() async throws {
        let model = try model()
        try await model.signIn(with: .apple)
        try await model.signOut()
        #expect(model.route == .getStarted)
        try await model.signIn(with: .apple)
        try await model.deleteAccount()
        #expect(model.route == .getStarted)
        #expect(model.user == nil)
    }

    @Test(arguments: [("2.0", Route.updateRequired), ("1.0", .getStarted)])
    func blocksVersionsOlderThanTheMinimum(minimum: String, route: Route) async throws {
        var services = Services.demo()
        services.flags = DemoFeatureFlags(flags: ["minimum-version": minimum])
        let model = try model(services: services, version: "1.0")
        await model.start()
        #expect(model.route == route)
    }

    @Test func changingLanguageReschedulesTheReminder() async throws {
        var services = Services.demo()
        let notifications = DemoNotificationService()
        services.notifications = notifications
        let model = try model(services: services)
        defaults.set(true, forKey: "reminderEnabled")
        defaults.set(8 * 60 + 30, forKey: "reminderMinutes")
        await model.applyLanguage("es")
        #expect(await notifications.reminder == ReminderTime(hour: 8, minute: 30))
        #expect(defaults.stringArray(forKey: "AppleLanguages") == ["es"])
        await model.applyLanguage("")
        #expect(defaults.persistentDomain(forName: suiteName)?["AppleLanguages"] == nil)
    }

    @Test func offersRestoreWhenAPurchaseIsNotAttached() async throws {
        let services = Services.demo()
        let model = try model(services: Services(
            auth: services.auth, subscriptions: LosesPurchaseOnLogIn(),
            profiles: services.profiles, analytics: services.analytics))
        try await model.signIn(with: .apple)
        #expect(model.needsRestore)
    }
}

private actor LosesPurchaseOnLogIn: SubscriptionService {
    private var subscribed = true
    func isSubscriber() -> Bool { subscribed }
    func plans() -> [Plan] { [] }
    func purchase(_ plan: Plan) -> Purchase { Purchase(isTrial: false, amount: 0, currency: "USD") }
    func restore() {}
    func logIn(userID: String) { subscribed = false }
    func logOut() {}
}
