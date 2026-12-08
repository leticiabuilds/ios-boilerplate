import SwiftUI

struct UpdateRequiredView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ContentUnavailableView {
            Label("Update required", systemImage: "arrow.down.app")
        } description: {
            Text("Install the latest version to keep using the app.")
        } actions: {
            if let id = model.config.appStoreID, let url = URL(string: "https://apps.apple.com/app/id\(id)") {
                Link("Open the App Store", destination: url)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}
