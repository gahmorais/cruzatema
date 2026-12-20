/// Locally saved purchases.
abstract interface class EntitlementStore {
  /// Whether [productId] is recorded as owned.
  Future<bool> isOwned(String productId);

  /// Records whether [productId] is owned.
  Future<void> setOwned(String productId, {required bool owned});
}

/// Free hints used per local day.
abstract interface class FreeHintStore {
  /// Hints used on [day] (`YYYY-MM-DD`).
  Future<int> usedOn(String day);

  /// Counts one more hint on [day].
  Future<void> use(String day);
}
