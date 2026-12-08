import StoreKit
import SwiftUI

struct ProfileView: View {
    @Environment(AppModel.self) private var model
    @State private var action = ActionRunner()
    @State private var managesSubscription = false
    @State private var confirmsDeletion = false

    var body: some View {
        NavigationStack {
            List {
                AvatarSection()
                ReminderSection()
                LanguageSection()
                Section("Subscription") {
                    Button("Manage subscription") { managesSubscription = true }
                    Button("Restore purchases") {
                        action.run { try await model.restorePurchases() }
                    }
                }
                Section("Help") {
                    if let support = URL(string: "mailto:\(model.config.supportEmail)") {
                        Link("Contact support", destination: support)
                    }
                    Link("Terms of use", destination: model.config.termsURL)
                    Link("Privacy policy", destination: model.config.privacyURL)
                }
                Section("Account") {
                    if model.config.loginRequired {
                        Button("Sign out") {
                            action.run { try await model.signOut() }
                        }
                        .accessibilityIdentifier("signOut")
                    }
                    Button("Delete account", role: .destructive) { confirmsDeletion = true }
                        .accessibilityIdentifier("deleteAccount")
                }
            }
            .navigationTitle("Profile")
            .manageSubscriptionsSheet(isPresented: $managesSubscription)
            .confirmationDialog("Delete your account?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
                Button("Delete account", role: .destructive) {
                    action.run { try await model.deleteAccount() }
                }
                .accessibilityIdentifier("confirmDeletion")
            } message: {
                Text("Your data is erased. This does not cancel your subscription: cancel it in Manage subscription.")
            }
            .actionState(action)
        }
    }
}
