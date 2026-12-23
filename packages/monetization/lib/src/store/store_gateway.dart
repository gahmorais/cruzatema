/// What the store says about this account and a non-consumable product.
enum Ownership {
  /// Bought, paid and acknowledged.
  owned,

  /// Bought, waiting for payment (for example, boleto). Grants nothing yet.
  pending,

  /// The account does not have it (never bought, or refunded).
  notOwned,

  /// Unknown (store unavailable, an error, or a platform that only answers
  /// through [StoreGateway.updates]).
  unknown,
}

/// A purchase event from the store, already verified on the device.
sealed class PurchaseUpdate {
  const new();
}

/// Paid and acknowledged: grants the product.
final class PurchaseGranted extends PurchaseUpdate {
  /// Creates the update.
  const new();
}

/// Started, waiting for payment.
final class PurchasePending extends PurchaseUpdate {
  /// Creates the update.
  const new();
}

/// The purchase failed.
final class PurchaseFailed extends PurchaseUpdate {
  /// Creates the update.
  const new();
}

/// The user closed the payment sheet.
final class PurchaseCanceled extends PurchaseUpdate {
  /// Creates the update.
  const new();
}

/// Store port for one non-consumable product. The UI only knows this
/// interface; the plugin stays in `InAppPurchaseStoreGateway` and tests use
/// `FakeStoreGateway`.
///
/// Verification is on the device only: there is no server.
abstract interface class StoreGateway {
  /// Results of purchases started by [buy] and of transactions the store
  /// delivers by itself (for example, a pending payment approved later).
  Stream<PurchaseUpdate> get updates;

  /// Price formatted by the store (for example, "R\$ 14,90"); `null` when
  /// the store or the product is unavailable.
  Future<String?> price();

  /// Opens the store's payment sheet; `true` if it opened. The result
  /// arrives through [updates].
  Future<bool> buy();

  /// Silent check when the app opens. Also acknowledges paid purchases
  /// that were not acknowledged yet.
  Future<Ownership> check();

  /// "Restore purchases", asked by the user.
  Future<Ownership> restore();
}
