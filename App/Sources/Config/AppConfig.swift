import Foundation

enum PaywallMode: String {
    case dismissible, hard, freemium
}

enum TrackingPrompt: String {
    case onLaunch = "on_launch", afterOnboarding = "after_onboarding", never
}

/// Values from app.config.yml, read from Info.plist.
struct AppConfig {
    let environment: String
    let urlScheme: String
    let termsURL: URL
    let privacyURL: URL
    let supportEmail: String
    let paywallMode: PaywallMode
    let loginRequired: Bool
    let entitlementID: String
    // Keys from .env. Nil means that service runs in demo mode.
    let supabaseURL: URL?
    let supabaseKey: String?
    let googleClientID: String?
    let revenueCatKey: String?
    let postHogKey: String?
    let postHogHost: String?
    let sentryDSN: String?
    let metaAppID: String?
    let metaClientToken: String?
    let tiktokAppID: String?
    let tiktokAccessToken: String?
    let appStoreID: String?
    let trackingPrompt: TrackingPrompt

    struct InvalidValue: Error, Equatable {
        let key: String
    }

    init(info: [String: Any]) throws {
        func string(_ key: String) throws -> String {
            guard let value = info[key] as? String, !value.isEmpty else { throw InvalidValue(key: key) }
            return value
        }
        func url(_ key: String) throws -> URL {
            guard let value = URL(string: try string(key)), value.scheme != nil else { throw InvalidValue(key: key) }
            return value
        }

        environment = try string("AppEnvironment")
        urlScheme = try string("AppURLScheme")
        termsURL = try url("AppTermsURL")
        privacyURL = try url("AppPrivacyURL")
        supportEmail = try string("AppSupportEmail")
        entitlementID = try string("AppEntitlementID")

        guard let mode = PaywallMode(rawValue: try string("AppPaywallMode")) else {
            throw InvalidValue(key: "AppPaywallMode")
        }
        paywallMode = mode
        loginRequired = try string("AppLoginRequired") == "true"

        func optional(_ key: String) -> String? {
            (info[key] as? String).flatMap { $0.isEmpty ? nil : $0 }
        }
        supabaseURL = optional("AppSupabaseURL").flatMap { URL(string: $0) }
        supabaseKey = optional("AppSupabaseKey")
        googleClientID = optional("AppGoogleClientID")
        revenueCatKey = optional("AppRevenueCatKey")
        postHogKey = optional("AppPostHogKey")
        postHogHost = optional("AppPostHogHost")
        sentryDSN = optional("AppSentryDSN")
        metaAppID = optional("AppMetaAppID")
        metaClientToken = optional("AppMetaClientToken")
        tiktokAppID = optional("AppTikTokAppID")
        tiktokAccessToken = optional("AppTikTokAccessToken")
        appStoreID = optional("AppStoreID")
        trackingPrompt = optional("AppTrackingPrompt").flatMap(TrackingPrompt.init) ?? .afterOnboarding
    }

    static func load(from bundle: Bundle = .main) -> AppConfig {
        do {
            return try AppConfig(info: bundle.infoDictionary ?? [:])
        } catch {
            fatalError("Invalid app configuration (\(error)). Check app.config.yml and run: make generate")
        }
    }
}
