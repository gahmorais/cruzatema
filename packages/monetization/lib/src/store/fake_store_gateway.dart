import 'dart:async';

import 'package:monetization/src/store/store_gateway.dart';

/// Programmable [StoreGateway] for tests. The purchase lives in memory.
final class FakeStoreGateway implements StoreGateway {
  /// Creates the fake.
  new({this.priceText = r'R$ 14,90', this.owned = false, this.nextBuy});

  /// Price shown; `null` simulates an unavailable store.
  String? priceText;

  /// Whether the account owns the product.
  bool owned;

  /// Result of the next purchase; `null` = [PurchaseGranted].
  PurchaseUpdate? nextBuy;

  /// What [check] and [restore] answer; `null` follows [owned].
  Ownership? ownership;

  /// Calls to [buy].
  int buyCalls = 0;

  /// Calls to [check].
  int checkCalls = 0;

  /// Calls to [restore].
  int restoreCalls = 0;

  final StreamController<PurchaseUpdate> _updates =
      StreamController<PurchaseUpdate>.broadcast();

  @override
  Stream<PurchaseUpdate> get updates => _updates.stream;

  /// Simulates a transaction delivered by the store (for example, a boleto
  /// approved later).
  void emit(PurchaseUpdate update) {
    if (update is PurchaseGranted) owned = true;
    _updates.add(update);
  }

  @override
  Future<String?> price() async => priceText;

  @override
  Future<bool> buy() async {
    buyCalls++;
    if (priceText == null) return false;
    final update = nextBuy ?? const PurchaseGranted();
    scheduleMicrotask(() => emit(update));
    return true;
  }

  Ownership get _ownership =>
      ownership ?? (owned ? Ownership.owned : Ownership.notOwned);

  @override
  Future<Ownership> check() async {
    checkCalls++;
    return _ownership;
  }

  @override
  Future<Ownership> restore() async {
    restoreCalls++;
    return _ownership;
  }

  /// Closes the update stream.
  Future<void> dispose() => _updates.close();
}
