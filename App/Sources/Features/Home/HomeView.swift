import SwiftUI
import WidgetKit

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var profile: Profile?
    @State private var showsPaywall = false

    var body: some View {
        NavigationStack {
            List {
                Section("Your data") {
                    if let name = profile?.displayName {
                        Text(verbatim: name)
                    } else {
                        Text("No data yet")
                    }
                }
                Section("Pro feature") {
                    if model.isSubscriber {
                        Label("Unlocked", systemImage: "lock.open")
                            .accessibilityIdentifier("proUnlocked")
                    } else {
                        Button("Unlock with Pro", systemImage: "lock") { showsPaywall = true }
                            .accessibilityIdentifier("proLocked")
                    }
                }
            }
            .navigationTitle("Home")
            .task(id: model.user?.id) {
                guard let user = model.user else { return }
                profile = try? await model.services.profiles.profile(for: user)
                if let name = profile?.displayName {
                    WidgetData.write(WidgetData(headline: name))
                    WidgetCenter.shared.reloadAllTimelines()
                }
            }
            .sheet(isPresented: $showsPaywall) {
                PaywallView(canClose: true) { showsPaywall = false }
            }
            .onChange(of: model.isSubscriber) { _, subscribed in
                if subscribed { showsPaywall = false }
            }
        }
    }
}
