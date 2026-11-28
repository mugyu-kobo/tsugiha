import StoreKit

/// The one-time 応援パック: no ads, a choice of stamp ink, a supporter mark.
/// The product must exist in App Store Connect with this ID (type: non-consumable).
/// For testing from Xcode, the scheme uses ios/Tsugiha.storekit instead of the real store.
@MainActor
final class SupportStore {
    static let productID = "com.mugyukobo.tsugiha.supporter"
    /// Tips (consumable, can be bought again and again): 駅弁をおごる / 特急券をおごる
    static let tipIDs = ["ekiben": "com.mugyukobo.tsugiha.tip.ekiben", "tokkyu": "com.mugyukobo.tsugiha.tip.tokkyu"]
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

    /// Display prices: "supporter", "ekiben", "tokkyu" → "¥300" (missing when the store has no such product yet).
    func prices() async -> [String: String] {
        let ids = [Self.productID] + Array(Self.tipIDs.values)
        let products = (try? await Product.products(for: ids)) ?? []
        var out: [String: String] = [:]
        for p in products {
            if p.id == Self.productID { out["price"] = p.displayPrice }
            for (kind, id) in Self.tipIDs where id == p.id { out[kind] = p.displayPrice }
        }
        return out
    }

    func tip(_ kind: String) async -> (ok: Bool, reason: String) {
        guard let id = Self.tipIDs[kind], let product = try? await Product.products(for: [id]).first else { return (false, "unavailable") }
        do {
            switch try await product.purchase() {
            case .success(.verified(let t)): await t.finish(); return (true, "bought")
            case .success(.unverified): return (false, "unverified")
            case .pending: return (false, "pending")
            case .userCancelled: return (false, "cancelled")
            @unknown default: return (false, "unknown")
            }
        } catch { return (false, "error") }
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
