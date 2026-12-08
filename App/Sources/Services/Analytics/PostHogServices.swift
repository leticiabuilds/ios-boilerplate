import PostHog

/// Only event names are sent. Never add typed text, photos or other personal content.
struct PostHogAnalyticsService: AnalyticsService {
    init(apiKey: String, host: String?) {
        let config = PostHogConfig(projectToken: apiKey, host: host ?? PostHogConfig.defaultHost)
        // No automatic capture of screens or taps: they could leak content.
        // Session recording is off by default; keep it that way.
        config.captureScreenViews = false
        config.captureElementInteractions = false
        PostHogSDK.shared.setup(config)
    }

    func track(_ event: String) { PostHogSDK.shared.capture(event) }
    func identify(userID: String) { PostHogSDK.shared.identify(userID) }
    func reset() { PostHogSDK.shared.reset() }
}

/// Needs PostHogAnalyticsService to be set up first.
struct PostHogFeatureFlags: FeatureFlagService {
    func refresh() async {
        await withCheckedContinuation { continuation in
            PostHogSDK.shared.reloadFeatureFlags { _ in continuation.resume() }
        }
    }

    func isEnabled(_ key: String) -> Bool { PostHogSDK.shared.isFeatureEnabled(key) }

    func payload(_ key: String) -> String? {
        PostHogSDK.shared.getFeatureFlagResult(key)?.payload as? String
    }
}
