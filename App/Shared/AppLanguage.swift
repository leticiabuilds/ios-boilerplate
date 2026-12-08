import Foundation

/// The language chosen in Profile. An empty code means: follow the phone.
enum AppLanguage {
    static let key = "appLanguage"

    /// Every localization shipped with the app, so a new one needs no code here.
    static var supported: [String] {
        // The bundle lists a language twice when Info.plist and its .lproj folder both declare it.
        Set(Bundle.main.localizations).subtracting(["Base"]).sorted()
    }

    /// The language to show: the choice, or the best match for the phone's languages.
    static func resolve(_ choice: String,
                        supported: [String] = supported,
                        phone: [String] = Locale.preferredLanguages) -> String {
        if supported.contains(choice) { return choice }
        return Bundle.preferredLocalizations(from: supported, forPreferences: phone).first ?? "en"
    }

    static func locale(for choice: String) -> Locale {
        let code = resolve(choice)
        // Keeps the phone's own date and number formats when the language already matches.
        let current = Locale.autoupdatingCurrent
        return choice.isEmpty && current.language.languageCode == Locale(identifier: code).language.languageCode
            ? current : Locale(identifier: code)
    }

    /// For text built outside SwiftUI views, such as notification content.
    static func bundle(for choice: String) -> Bundle {
        Bundle.main.path(forResource: resolve(choice), ofType: "lproj").flatMap(Bundle.init) ?? .main
    }

    /// The language's name written in that language.
    static func name(of code: String) -> String {
        let locale = Locale(identifier: code)
        return (locale.localizedString(forIdentifier: code) ?? code).capitalized(with: locale)
    }
}
