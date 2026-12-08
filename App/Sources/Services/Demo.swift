import Foundation

/// In-memory services, so the app runs without any account or key.

actor DemoAuthService: AuthService {
    private var user: User?

    func currentUser() -> User? { user }

    func signIn(with provider: AuthProvider) -> User {
        let signedIn = User(id: "demo-user")
        user = signedIn
        return signedIn
    }

    func signInAnonymously() -> User {
        let anonymous = User(id: "demo-anonymous")
        user = anonymous
        return anonymous
    }

    func signOut() { user = nil }

    func deleteAccount() { user = nil }
}

actor DemoSubscriptionService: SubscriptionService {
    private var subscribed = false

    func isSubscriber() -> Bool { subscribed }

    func plans() -> [Plan] {
        let bundle = AppLanguage.bundle(for: UserDefaults.standard.string(forKey: AppLanguage.key) ?? "")
        return [
            Plan(id: "monthly", title: String(localized: "Monthly", bundle: bundle), price: "$4.99", period: BillingPeriod(value: 1, unit: .month)),
            Plan(id: "annual", title: String(localized: "Annual", bundle: bundle), price: "$29.99", period: BillingPeriod(value: 1, unit: .year)),
        ]
    }

    func purchase(_ plan: Plan) -> Purchase {
        subscribed = true
        return Purchase(isTrial: false, amount: 4.99, currency: "USD")
    }

    /// There is nothing to restore in demo mode.
    func restore() {}

    func logIn(userID: String) {}

    func logOut() {}
}

actor DemoProfileService: ProfileService {
    private var avatars: [String: Data] = [:]

    func profile(for user: User) -> Profile {
        Profile(displayName: "Demo User")
    }

    func avatar(for user: User) -> Data? { avatars[user.id] }

    func setAvatar(_ jpeg: Data, for user: User) { avatars[user.id] = jpeg }

    func clearCache() { avatars = [:] }
}

struct DemoAnalyticsService: AnalyticsService {
    func track(_ event: String) {
        print("[analytics] \(event)")
    }

    func identify(userID: String) {}
    func reset() {}
}

struct DemoFeatureFlags: FeatureFlagService {
    var flags: [String: String] = [:]
    func refresh() {}
    func isEnabled(_ key: String) -> Bool { flags[key] != nil }
    func payload(_ key: String) -> String? { flags[key] }
}
