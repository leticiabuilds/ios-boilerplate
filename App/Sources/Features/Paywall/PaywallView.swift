import SwiftUI

struct PaywallView: View {
    let canClose: Bool
    let onClose: () async -> Void

    @Environment(AppModel.self) private var model
    @State private var plans: [Plan] = []
    @State private var action = ActionRunner()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(plans) { plan in
                        Button {
                            action.run { try await model.purchase(plan) }
                        } label: {
                            LabeledContent(plan.title, value: plan.price)
                        }
                        .accessibilityIdentifier("plan.\(plan.id)")
                    }
                }
                Section {
                    Button("Restore purchases") {
                        action.run { try await model.restorePurchases() }
                    }
                    Link("Terms of use", destination: model.config.termsURL)
                    Link("Privacy policy", destination: model.config.privacyURL)
                }
            }
            .navigationTitle("Go Pro")
            .toolbar {
                if canClose {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") {
                            Task { await onClose() }
                        }
                        .accessibilityIdentifier("paywallClose")
                    }
                }
            }
            .task { action.run { plans = try await model.services.subscriptions.plans() } }
            .actionState(action)
        }
    }
}
