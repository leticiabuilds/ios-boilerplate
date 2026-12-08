import Foundation

/// `<url_scheme>://home`, `://profile`, `://paywall`
enum DeepLink: String {
    case home, profile, paywall

    init?(url: URL, scheme: String) {
        guard url.scheme == scheme, let host = url.host() else { return nil }
        self.init(rawValue: host)
    }
}
