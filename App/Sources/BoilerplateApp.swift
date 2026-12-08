import GoogleSignIn
import SwiftUI

@main
struct BoilerplateApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var model: AppModel

    init() {
        let config = AppConfig.load()
        _model = State(initialValue: AppModel(config: config, services: .make(config: config)))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .task {
                    delegate.model = model
                    await model.start()
                    await model.requestTracking(at: .onLaunch)
                    await model.refreshFlags()
                }
                .onOpenURL { url in
                    if !GIDSignIn.sharedInstance.handle(url) { model.open(url) }
                }
        }
    }
}
