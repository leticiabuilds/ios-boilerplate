import Foundation

/// Asks for an App Store review once per version, from the third visit to the app on.
/// iOS also limits how often the dialog really appears.
struct ReviewPrompt {
    static let minimumVisits = 3
    let defaults: UserDefaults
    let version: String

    func shouldAskAfterVisit() -> Bool {
        let visits = defaults.integer(forKey: "reviewVisits") + 1
        defaults.set(visits, forKey: "reviewVisits")
        guard visits >= Self.minimumVisits, defaults.string(forKey: "reviewedVersion") != version else { return false }
        defaults.set(version, forKey: "reviewedVersion")
        return true
    }
}
