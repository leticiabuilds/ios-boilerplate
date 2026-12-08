import StoreKit
import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    @State private var action = ActionRunner()
    @State private var showsPaywall = false
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.selectedTab) {
            Tab("Home", systemImage: "house", value: DeepLink.home) { HomeView() }
            Tab("Profile", systemImage: "person", value: DeepLink.profile) { ProfileView() }
        }
        .alert("Restore your purchase?", isPresented: $model.needsRestore) {
            Button("Restore purchases") {
                action.run { try await model.restorePurchases() }
            }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Your purchase is not linked to this account yet.")
        }
        .actionState(action)
        .sheet(isPresented: $showsPaywall) {
            PaywallView(canClose: true) { showsPaywall = false }
        }
        .onChange(of: model.pendingLink, initial: true) { _, link in
            guard let link else { return }
            if link == .paywall {
                showsPaywall = !model.isSubscriber
            } else {
                model.selectedTab = link
            }
            model.pendingLink = nil
        }
        .onChange(of: model.isSubscriber) { _, subscribed in
            if subscribed { showsPaywall = false }
        }
        .task {
            if model.shouldAskForReview() {
                requestReview()
            }
        }
    }
}
