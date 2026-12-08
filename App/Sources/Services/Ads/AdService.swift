import AppTrackingTransparency
import FacebookCore
import Foundation
import TikTokBusinessSDK

/// Paid acquisition. Ad networks only learn about install, trial and purchase:
/// never add events about how the app is used.
@MainActor
protocol AdService: Sendable {
    var isActive: Bool { get }
    func trialStarted()
    func purchased(amount: Decimal, currency: String)
}

struct NoAds: AdService {
    var isActive: Bool { false }
    func trialStarted() {}
    func purchased(amount: Decimal, currency: String) {}
}

struct MetaAds: AdService {
    var isActive: Bool { true }

    init(appID: String, clientToken: String) {
        Settings.shared.appID = appID
        Settings.shared.clientToken = clientToken
        Settings.shared.isAutoLogAppEventsEnabled = false
        ApplicationDelegate.shared.initializeSDK()
        AppEvents.shared.activateApp()
    }

    func trialStarted() { AppEvents.shared.logEvent(.startTrial) }

    func purchased(amount: Decimal, currency: String) {
        AppEvents.shared.logPurchase(amount: NSDecimalNumber(decimal: amount).doubleValue, currency: currency)
    }
}

struct TikTokAds: AdService {
    var isActive: Bool { true }

    init?(accessToken: String, appStoreID: String, tiktokAppID: String) {
        guard let config = TikTokConfig(accessToken: accessToken, appId: appStoreID, tiktokAppId: tiktokAppID) else {
            return nil
        }
        config.disableLaunchTracking()
        config.disableRetentionTracking()
        config.disablePaymentTracking()
        config.disableAutoEnhancedDataPostbackEvent()
        TikTokBusiness.initializeSdk(config)
    }

    func trialStarted() {
        TikTokBusiness.trackTTEvent(TikTokBaseEvent(eventName: "StartTrial"))
    }

    func purchased(amount: Decimal, currency: String) {
        TikTokBusiness.trackTTEvent(TikTokBaseEvent(
            eventName: "Purchase",
            properties: ["value": NSDecimalNumber(decimal: amount), "currency": currency],
            eventId: nil))
    }
}

struct AllAds: AdService {
    let services: [any AdService]
    var isActive: Bool { services.contains { $0.isActive } }
    func trialStarted() { services.forEach { $0.trialStarted() } }
    func purchased(amount: Decimal, currency: String) {
        services.forEach { $0.purchased(amount: amount, currency: currency) }
    }
}

enum Tracking {
    /// iOS shows the dialog only once, and only while the app is active.
    static func requestPermission() async {
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }
}
