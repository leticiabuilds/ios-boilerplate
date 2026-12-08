import Sentry

enum CrashReporting {
    static func start(dsn: String, environment: String) {
        SentrySDK.start { options in
            options.dsn = dsn
            options.environment = environment
            options.sendDefaultPii = false
            // Request URLs can contain identifiers.
            options.enableNetworkBreadcrumbs = false
        }
    }
}
