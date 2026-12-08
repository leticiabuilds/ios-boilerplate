import Foundation
import Testing
@testable import App

struct AppConfigTests {
    @Test func readsValues() throws {
        var info = configFixture
        info["AppPaywallMode"] = "hard"
        info["AppLoginRequired"] = "false"
        let config = try AppConfig(info: info)
        #expect(config.paywallMode == .hard)
        #expect(!config.loginRequired)
        #expect(config.termsURL.host() == "example.com")
    }

    @Test(arguments: ["AppPaywallMode", "AppTermsURL", "AppSupportEmail"])
    func rejectsEmptyValue(key: String) {
        var info = configFixture
        info[key] = ""
        #expect(throws: AppConfig.InvalidValue(key: key)) {
            try AppConfig(info: info)
        }
    }

    /// Catches a mismatch between project.yml, configure.py and AppConfig.
    @Test func generatedInfoPlistIsValid() throws {
        _ = try AppConfig(info: Bundle.main.infoDictionary ?? [:])
    }
}
