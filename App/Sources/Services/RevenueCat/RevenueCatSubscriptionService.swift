import RevenueCat

struct RevenueCatSubscriptionService: SubscriptionService {
    let entitlementID: String

    struct UnknownPlan: Error {}

    init(apiKey: String, entitlementID: String) {
        self.entitlementID = entitlementID
        Purchases.configure(withAPIKey: apiKey)
        // Apple Ads attribution. Needs no tracking permission.
        Purchases.shared.attribution.enableAdServicesAttributionTokenCollection()
    }

    func isSubscriber() async -> Bool {
        // RevenueCat answers from its cache without a connection.
        let info = try? await Purchases.shared.customerInfo()
        return info?.entitlements[entitlementID]?.isActive == true
    }

    func plans() async throws -> [Plan] {
        let packages = try await Purchases.shared.offerings().current?.availablePackages ?? []
        return packages.map {
            Plan(id: $0.identifier, title: $0.storeProduct.localizedTitle, price: $0.storeProduct.localizedPriceString)
        }
    }

    func purchase(_ plan: Plan) async throws -> Purchase {
        let packages = try await Purchases.shared.offerings().current?.availablePackages ?? []
        guard let package = packages.first(where: { $0.identifier == plan.id }) else { throw UnknownPlan() }
        let result = try await Purchases.shared.purchase(package: package)
        if result.userCancelled { throw CancellationError() }
        return Purchase(
            isTrial: result.customerInfo.entitlements[entitlementID]?.periodType == .trial,
            amount: package.storeProduct.price,
            currency: package.storeProduct.currencyCode ?? "USD")
    }

    func restore() async throws {
        _ = try await Purchases.shared.restorePurchases()
    }

    func logIn(userID: String) async throws {
        _ = try await Purchases.shared.logIn(userID)
    }

    func logOut() async throws {
        guard !Purchases.shared.isAnonymous else { return }
        _ = try await Purchases.shared.logOut()
    }
}
