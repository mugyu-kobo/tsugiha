import StoreKit

/// The one-time 応援パック: no ads, a choice of stamp ink, a supporter mark.
/// The product must exist in App Store Connect with this ID (type: non-consumable).
/// For testing from Xcode, the scheme uses ios/Tsugiha.storekit instead of the real store.
@MainActor
final class SupportStore {
    static let productID = "com.mugyukobo.tsugiha.supporter"
    private let onChange: (Bool) -> Void
    private var updates: Task<Void, Never>?

    init(onChange: @escaping (Bool) -> Void) {
        self.onChange = onChange
        // purchases approved later (Ask to Buy), refunds, or bought on another device
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                if let self { self.onChange(await self.isSupporter()) }
            }
        }
    }

    deinit { updates?.cancel() }

    func isSupporter() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productID, t.revocationDate == nil { return true }
        }
        return false
    }

    func product() async -> Product? {
        try? await Product.products(for: [Self.productID]).first
    }

    func buy() async -> (ok: Bool, reason: String) {
        guard let product = await product() else { return (false, "unavailable") }
        do {
            switch try await product.purchase() {
            case .success(.verified(let t)):
                await t.finish()
                return (true, "bought")
            case .success(.unverified):
                return (false, "unverified")
            case .pending:
                return (false, "pending")
            case .userCancelled:
                return (false, "cancelled")
            @unknown default:
                return (false, "unknown")
            }
        } catch {
            return (false, "error")
        }
    }

    func restore() async -> Bool {
        try? await AppStore.sync()
        return await isSupporter()
    }
}
