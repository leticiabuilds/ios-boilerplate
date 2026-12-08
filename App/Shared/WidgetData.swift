import Foundation

/// What the app shares with the widgets, through the App Group.
struct WidgetData: Codable, Equatable {
    var headline: String

    private static let key = "widgetData"

    static var sharedDefaults: UserDefaults? {
        (Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String)
            .flatMap { UserDefaults(suiteName: $0) }
    }

    static func read(from defaults: UserDefaults? = sharedDefaults) -> WidgetData? {
        defaults?.data(forKey: key).flatMap { try? JSONDecoder().decode(WidgetData.self, from: $0) }
    }

    /// Pass nil to erase.
    static func write(_ value: WidgetData?, to defaults: UserDefaults? = sharedDefaults) {
        defaults?.set(value.flatMap { try? JSONEncoder().encode($0) }, forKey: key)
    }
}
