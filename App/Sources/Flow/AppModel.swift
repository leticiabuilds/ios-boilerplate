import Foundation
import Observation
import WidgetKit

enum Route: Equatable {
    case launching, getStarted, onboarding, paywall, login, main, updateRequired
}

/// Owns the session and decides which screen is shown.
@MainActor
@Observable
final class AppModel {
    private(set) var route: Route = .launching
    private(set) var user: User?
    private(set) var isSubscriber = false
    /// A purchase made before signing in was not attached to this account.
    var needsRestore = false
    /// A deep link waiting for the main screen.
    var pendingLink: DeepLink?
    /// Kept here so that it survives a change of language.
    var selectedTab = DeepLink.home
    private var countedVisit = false
    private var pushToken: String?

    let config: AppConfig
    let services: Services
    private let defaults: UserDefaults
    private static let onboardedKey = "hasCompletedOnboarding"

    private let version: String

    init(config: AppConfig, services: Services, defaults: UserDefaults = .standard,
         version: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0") {
        self.version = version
        self.config = config
        self.services = services
        self.defaults = defaults
    }

    private var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Self.onboardedKey) }
        set { defaults.set(newValue, forKey: Self.onboardedKey) }
    }

    private var mustPay: Bool { config.paywallMode == .hard && !isSubscriber }

    func start() async {
        if requiresUpdate() {
            route = .updateRequired
            return
        }
        user = await services.auth.currentUser()
        await attachPurchases()
        isSubscriber = await services.subscriptions.isSubscriber()

        let returning = config.loginRequired ? user != nil : hasCompletedOnboarding
        if returning {
            await enterMain()
        } else {
            route = .getStarted
        }
    }

    /// The "minimum-version" flag carries the oldest version still allowed, as its payload.
    private func requiresUpdate() -> Bool {
        guard let minimum = services.flags.payload("minimum-version") else { return false }
        return AppVersion.isOlder(version, than: minimum)
    }

    /// Runs after start(), without delaying the first screen.
    func refreshFlags() async {
        await services.flags.refresh()
        if requiresUpdate() { route = .updateRequired }
    }

    func requestTracking(at moment: TrackingPrompt) async {
        guard config.trackingPrompt == moment, services.ads.isActive else { return }
        await Tracking.requestPermission()
    }

    func getStarted() {
        services.analytics.track("get_started")
        route = .onboarding
    }

    func alreadyHaveAccount() {
        route = .login
    }

    func completeOnboarding() async {
        services.analytics.track("onboarding_completed")
        await requestTracking(at: .afterOnboarding)
        if config.paywallMode != .freemium && !isSubscriber {
            route = .paywall
        } else {
            await leavePaywall()
        }
    }

    /// The close button of the paywall. Ignored when the paywall is mandatory.
    func dismissPaywall() async {
        guard !mustPay else { return }
        await leavePaywall()
    }

    func purchase(_ plan: Plan) async throws {
        let purchase = try await services.subscriptions.purchase(plan)
        if purchase.isTrial {
            services.analytics.track("trial_started")
            services.ads.trialStarted()
        } else {
            services.analytics.track("purchased")
            services.ads.purchased(amount: purchase.amount, currency: purchase.currency)
        }
        await afterTransaction()
    }

    func restorePurchases() async throws {
        try await services.subscriptions.restore()
        await afterTransaction()
    }

    func signIn(with provider: AuthProvider) async throws {
        let wasSubscriber = await services.subscriptions.isSubscriber()
        user = try await services.auth.signIn(with: provider)
        await attachPurchases()
        isSubscriber = await services.subscriptions.isSubscriber()
        needsRestore = wasSubscriber && !isSubscriber
        services.analytics.track("signed_in")
        await enterMain()
    }

    /// Links received before the main screen are kept until it appears.
    func open(_ url: URL) {
        if let link = DeepLink(url: url, scheme: config.urlScheme) {
            pendingLink = link
        }
    }

    /// True when this launch is the moment to ask for a review.
    func shouldAskForReview() -> Bool {
        guard !countedVisit else { return false }
        countedVisit = true
        return ReviewPrompt(defaults: defaults, version: version).shouldAskAfterVisit()
    }

    func applyLanguage(_ choice: String) async {
        // System screens (photo picker, permission dialogs) follow this from the next launch.
        if choice.isEmpty {
            defaults.removeObject(forKey: "AppleLanguages")
        } else {
            defaults.set([choice], forKey: "AppleLanguages")
        }
        WidgetData.sharedDefaults?.set(choice, forKey: AppLanguage.key)
        WidgetCenter.shared.reloadAllTimelines()
        // The scheduled reminder has fixed text, so it is scheduled again in the new language.
        if defaults.bool(forKey: "reminderEnabled") {
            let minutes = defaults.object(forKey: "reminderMinutes") as? Int ?? Reminder.defaultMinutes
            try? await Reminder.schedule(minutes: minutes, language: choice, with: services.notifications)
        }
    }

    func enableNotifications() async throws -> Bool {
        guard try await services.notifications.requestPermission() else { return false }
        await services.notifications.registerForPush()
        return true
    }

    func receivedPushToken(_ token: String) async {
        pushToken = token
        guard user != nil else { return }
        // Retried on the next launch, when iOS hands the token over again.
        try? await services.devices.register(token: token)
    }

    func signOut() async throws {
        // Before signing out, while still allowed to: this phone stops receiving this account's pushes.
        if let pushToken { try? await services.devices.unregister(token: pushToken) }
        try await services.auth.signOut()
        await reset()
    }

    func deleteAccount() async throws {
        try await services.auth.deleteAccount()
        await reset()
    }

    private func attachPurchases() async {
        guard let user else { return }
        services.analytics.identify(userID: user.id)
        // Failing (offline) must not block sign in; it is retried on the next launch.
        try? await services.subscriptions.logIn(userID: user.id)
    }

    private func afterTransaction() async {
        isSubscriber = await services.subscriptions.isSubscriber()
        if isSubscriber && route == .paywall {
            await leavePaywall()
        }
    }

    private func leavePaywall() async {
        if config.loginRequired && user == nil {
            route = .login
        } else {
            await enterMain()
        }
    }

    private func enterMain() async {
        if mustPay {
            route = .paywall
            return
        }
        if !config.loginRequired && user == nil {
            // Without a connection the app still opens; the session is retried on next launch.
            user = try? await services.auth.signInAnonymously()
            await attachPurchases()
        }
        hasCompletedOnboarding = true
        route = .main
        if await services.notifications.isAuthorized() {
            await services.notifications.registerForPush()
        }
    }

    private func reset() async {
        user = nil
        needsRestore = false
        services.analytics.reset()
        try? await services.subscriptions.logOut()
        await services.profiles.clearCache()
        await services.notifications.cancelDailyReminder()
        defaults.removeObject(forKey: "reminderEnabled")
        WidgetData.write(nil)
        WidgetCenter.shared.reloadAllTimelines()
        pendingLink = nil
        selectedTab = .home
        hasCompletedOnboarding = false
        isSubscriber = await services.subscriptions.isSubscriber()
        route = .getStarted
    }
}
