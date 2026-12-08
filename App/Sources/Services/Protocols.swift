import Foundation

struct User: Equatable, Sendable {
    /// Lowercase UUID, as the backend and RevenueCat store it.
    let id: String
}

enum AuthProvider: Sendable {
    case apple, google
}

struct Plan: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let price: String
    /// `nil` for a purchase that does not renew.
    var period: BillingPeriod?
}

struct BillingPeriod: Equatable, Sendable {
    enum Unit: Sendable { case day, week, month, year }
    let value: Int
    let unit: Unit
}

/// What was bought, for ad attribution.
struct Purchase: Equatable, Sendable {
    let isTrial: Bool
    let amount: Decimal
    let currency: String
}

struct Profile: Equatable, Codable, Sendable {
    let displayName: String?

    enum CodingKeys: String, CodingKey {
        case displayName = "display_name"
    }
}

protocol AuthService: Sendable {
    func currentUser() async -> User?
    func signIn(with provider: AuthProvider) async throws -> User
    /// Used when login_required is false.
    func signInAnonymously() async throws -> User
    func signOut() async throws
    func deleteAccount() async throws
}

protocol SubscriptionService: Sendable {
    func isSubscriber() async -> Bool
    func plans() async throws -> [Plan]
    func purchase(_ plan: Plan) async throws -> Purchase
    func restore() async throws
    /// Attaches purchases, including anonymous ones, to the account.
    func logIn(userID: String) async throws
    func logOut() async throws
}

protocol ProfileService: Sendable {
    func profile(for user: User) async throws -> Profile
    func avatar(for user: User) async throws -> Data?
    /// `jpeg` must already be resized.
    func setAvatar(_ jpeg: Data, for user: User) async throws
    /// Called on sign out, so the next person does not see cached data.
    func clearCache() async
}

protocol AnalyticsService: Sendable {
    func track(_ event: String)
    func identify(userID: String)
    func reset()
}

protocol FeatureFlagService: Sendable {
    /// Downloads the latest values. Without a connection the cached ones stay.
    func refresh() async
    func isEnabled(_ key: String) -> Bool
    func payload(_ key: String) -> String?
}
