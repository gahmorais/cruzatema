import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:monetization/src/log.dart';
import 'package:monetization/src/store/store_gateway.dart';

/// Lists the account's Google Play purchases (`queryPastPurchases`).
typedef PastPurchasesQuery = Future<QueryPurchaseDetailsResponse> Function();

/// [StoreGateway] backed by `in_app_purchase` (Google Play Billing on
/// Android, StoreKit on iOS), for the non-consumable [productId].
/// Verification is on the device only.
///
/// On Android the check uses [PastPurchasesQuery], not `restorePurchases`:
/// the latter marks even purchases with pending payment as `restored`, and
/// does not report when the account lacks the purchase (which prevents
/// revoking after a refund).
///
/// On iOS ([PastPurchasesQuery] `null`) transactions arrive through
/// `purchaseStream` (the store redelivers unfinished ones on every launch)
/// and "restore purchases" uses `restorePurchases`.
final class InAppPurchaseStoreGateway implements StoreGateway {
  /// Creates the gateway for [productId].
  new(this._store, {required this.productId, this._queryPastPurchases}) {
    // Subscribe at once: the store delivers pending transactions on launch.
    _subscription = _store.purchaseStream.listen(
      (purchases) => unawaited(_onPurchases(purchases)),
      onError: (Object error, StackTrace stack) =>
          log('purchaseStream error', error: error, stackTrace: stack),
    );
  }

  /// The gateway for [productId] on this device: Play Billing's past
  /// purchases on Android, the purchase stream on iOS.
  factory forDevice(String productId) {
    final store = InAppPurchase.instance;
    return InAppPurchaseStoreGateway(
      store,
      productId: productId,
      queryPastPurchases: defaultTargetPlatform == TargetPlatform.android
          ? store
                .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
                .queryPastPurchases
          : null,
    );
  }

  final InAppPurchase _store;

  /// Product sold.
  final String productId;

  final PastPurchasesQuery? _queryPastPurchases;
  final StreamController<PurchaseUpdate> _updates =
      StreamController<PurchaseUpdate>.broadcast();
  late final StreamSubscription<List<PurchaseDetails>> _subscription;
  ProductDetails? _product;

  @override
  Stream<PurchaseUpdate> get updates => _updates.stream;

  /// Stops listening to the store.
  Future<void> dispose() async {
    await _subscription.cancel();
    await _updates.close();
  }

  @override
  Future<String?> price() async => (await _loadProduct())?.price;

  Future<ProductDetails?> _loadProduct() async {
    if (_product case final product?) return product;
    try {
      if (!await _store.isAvailable()) return null;
      final response = await _store.queryProductDetails({productId});
      if (response.error case final error?) {
        log('Product not loaded: ${error.message}');
      }
      return _product = response.productDetails
          .where((p) => p.id == productId)
          .firstOrNull;
    } on Object catch (error, stack) {
      log('Store query failed', error: error, stackTrace: stack);
      return null;
    }
  }

  @override
  Future<bool> buy() async {
    final product = await _loadProduct();
    if (product == null) return false;
    try {
      return await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
    } on Object catch (error, stack) {
      log('Could not open the purchase', error: error, stackTrace: stack);
      return false;
    }
  }

  @override
  Future<Ownership> check() async {
    final query = _queryPastPurchases;
    if (query == null) return Ownership.unknown;
    try {
      final response = await query();
      if (response.error case final error?) {
        log('Purchases not loaded: ${error.message}');
        return Ownership.unknown;
      }
      final purchase = response.pastPurchases
          .where((p) => p.productID == productId)
          .firstOrNull;
      if (purchase == null) return Ownership.notOwned;
      if (!_isPaid(purchase)) return Ownership.pending;
      await _acknowledge(purchase);
      return Ownership.owned;
    } on Object catch (error, stack) {
      log('Purchase check failed', error: error, stackTrace: stack);
      return Ownership.unknown;
    }
  }

  @override
  Future<Ownership> restore() async {
    if (_queryPastPurchases != null) return await check();
    try {
      await _store.restorePurchases();
    } on Object catch (error, stack) {
      log('Restore failed', error: error, stackTrace: stack);
    }
    return Ownership.unknown;
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      // On Android, cancellations and errors (for example, "item already
      // owned") arrive without the purchase, with an empty `productID`.
      // This gateway sells one product, so they are about it.
      if (purchase.productID case final id when id != productId && id != '') {
        continue;
      }
      final update = switch (purchase.status) {
        PurchaseStatus.pending => const PurchasePending(),
        PurchaseStatus.purchased ||
        PurchaseStatus.restored => await _onPurchased(purchase),
        PurchaseStatus.error => await _onError(purchase),
        PurchaseStatus.canceled => await _finish(
          purchase,
          const PurchaseCanceled(),
        ),
      };
      _updates.add(update);
    }
  }

  Future<PurchaseUpdate> _onPurchased(PurchaseDetails purchase) async {
    if (!_isPaid(purchase)) return const PurchasePending();
    await _acknowledge(purchase);
    return const PurchaseGranted();
  }

  /// "Item already owned" (for example, bought on another device) arrives
  /// as an error: check the account before reporting a failure.
  Future<PurchaseUpdate> _onError(PurchaseDetails purchase) async {
    log('Purchase failed: ${purchase.error?.message}');
    await _finish(purchase, const PurchaseFailed());
    return await check() == Ownership.owned
        ? const PurchaseGranted()
        : const PurchaseFailed();
  }

  /// iOS redelivers unfinished transactions forever, even failed ones. On
  /// Android, finishing means acknowledging, which only applies to paid
  /// purchases.
  Future<PurchaseUpdate> _finish(
    PurchaseDetails purchase,
    PurchaseUpdate update,
  ) async {
    if (purchase is! GooglePlayPurchaseDetails) await _acknowledge(purchase);
    return update;
  }

  /// On Android, `purchased`/`restored` does not mean paid:
  /// `restorePurchases` marks pending ones as `restored`. The Play Billing
  /// state decides.
  static bool _isPaid(PurchaseDetails purchase) => switch (purchase) {
    GooglePlayPurchaseDetails(:final billingClientPurchase) =>
      billingClientPurchase.purchaseState == PurchaseStateWrapper.purchased,
    _ => true,
  };

  /// Acknowledges the purchase. Without it Google Play refunds it within 3
  /// days. If it fails, the next check tries again.
  Future<void> _acknowledge(PurchaseDetails purchase) async {
    if (!purchase.pendingCompletePurchase) return;
    try {
      await _store.completePurchase(purchase);
    } on Object catch (error, stack) {
      log('Acknowledge failed', error: error, stackTrace: stack);
    }
  }
}
