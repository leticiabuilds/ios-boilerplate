import SwiftUI

struct PaywallView: View {
    let canClose: Bool
    let onClose: () async -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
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
                            LabeledContent {
                                Text(plan.price)
                            } label: {
                                Text(plan.title)
                                if let period = plan.period {
                                    billing(period)
                                }
                            }
                        }
                        .accessibilityIdentifier("plan.\(plan.id)")
                    }
                } footer: {
                    // App Review asks for these terms next to the prices (guideline 3.1.2).
                    if plans.contains(where: { $0.period != nil }) {
                        Text("Subscriptions renew automatically unless cancelled at least 24 hours before the period ends. Payment is charged to your Apple Account. Manage or cancel them in your Apple Account settings.")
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

    private func billing(_ period: BillingPeriod) -> Text {
        if period.value == 1 {
            return switch period.unit {
            case .day: Text("Billed daily")
            case .week: Text("Billed weekly")
            case .month: Text("Billed monthly")
            case .year: Text("Billed yearly")
            }
        }
        var calendar = Calendar.current
        calendar.locale = locale
        let formatter = DateComponentsFormatter()
        formatter.calendar = calendar
        formatter.unitsStyle = .full
        let components = switch period.unit {
        case .day: DateComponents(day: period.value)
        case .week: DateComponents(weekOfMonth: period.value)
        case .month: DateComponents(month: period.value)
        case .year: DateComponents(year: period.value)
        }
        formatter.allowedUnits = [.day, .weekOfMonth, .month, .year]
        return Text("Billed every \(formatter.string(from: components) ?? "")")
    }
}
