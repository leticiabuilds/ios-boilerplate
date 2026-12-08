import Foundation
import Supabase

struct Services: Sendable {
    let auth: any AuthService
    let subscriptions: any SubscriptionService
    let profiles: any ProfileService
    let analytics: any AnalyticsService
    var notifications: any NotificationService = DemoNotificationService()
    var devices: any DeviceService = DemoDeviceService()
    var flags: any FeatureFlagService = DemoFeatureFlags()
    var ads: any AdService = NoAds()

    static func demo() -> Services {
        Services(
            auth: DemoAuthService(),
            subscriptions: DemoSubscriptionService(),
            profiles: DemoProfileService(),
            analytics: DemoAnalyticsService()
        )
    }

    /// Each service is real when its keys are filled in, and a demo otherwise.
    @MainActor
    static func make(config: AppConfig) -> Services {
        // Tests never reach real accounts.
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return demo() }

        var auth: any AuthService = DemoAuthService()
        var profiles: any ProfileService = DemoProfileService()
        var devices: any DeviceService = DemoDeviceService()
        if let url = config.supabaseURL, let key = config.supabaseKey {
            let client = SupabaseClient(supabaseURL: url, supabaseKey: key)
            auth = SupabaseAuthService(client: client, googleClientID: config.googleClientID)
            profiles = CachedProfileService(source: SupabaseProfileService(client: client))
            devices = SupabaseDeviceService(client: client)
        }

        var subscriptions: any SubscriptionService = DemoSubscriptionService()
        if let key = config.revenueCatKey {
            subscriptions = RevenueCatSubscriptionService(apiKey: key, entitlementID: config.entitlementID)
        }

        if let dsn = config.sentryDSN {
            CrashReporting.start(dsn: dsn, environment: config.environment)
        }

        var analytics: any AnalyticsService = DemoAnalyticsService()
        var flags: any FeatureFlagService = DemoFeatureFlags()
        if let key = config.postHogKey {
            analytics = PostHogAnalyticsService(apiKey: key, host: config.postHogHost)
            flags = PostHogFeatureFlags()
        }

        var ads: [any AdService] = []
        if let id = config.metaAppID, let token = config.metaClientToken {
            ads.append(MetaAds(appID: id, clientToken: token))
        }
        if let token = config.tiktokAccessToken, let appStoreID = config.appStoreID, let id = config.tiktokAppID,
           let tiktok = TikTokAds(accessToken: token, appStoreID: appStoreID, tiktokAppID: id) {
            ads.append(tiktok)
        }

        return Services(auth: auth, subscriptions: subscriptions, profiles: profiles, analytics: analytics,
                        notifications: SystemNotificationService(), devices: devices,
                        flags: flags, ads: AllAds(services: ads))
    }
}
