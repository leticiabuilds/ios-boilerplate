import SwiftUI

struct LanguageSection: View {
    @AppStorage(AppLanguage.key) private var language = ""

    var body: some View {
        Section {
            Picker("Language", selection: $language) {
                Text("Automatic").tag("")
                ForEach(AppLanguage.supported, id: \.self) { code in
                    Text(verbatim: AppLanguage.name(of: code)).tag(code)
                }
            }
            .accessibilityIdentifier("language")
        }
    }
}
