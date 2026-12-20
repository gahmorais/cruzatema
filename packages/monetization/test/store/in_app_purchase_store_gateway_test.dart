import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:mocktail/mocktail.dart';
import 'package:monetization/monetization.dart';

class _MockStore extends Mock implements InAppPurchase;

const _productId = 'remove_ads';

final _product = ProductDetails(
  id: _productId,
  title: 'Remover anúncios',
  description: '',
  price: r'R$ 14,90',
  rawPrice: 9.9,
  currencyCode: 'BRL',
);

/// A Google Play purchase as the plugin delivers it.
GooglePlayPurchaseDetails _play({
  String product = _productId,
  PurchaseStateWrapper state = PurchaseStateWrapper.purchased,
  PurchaseStatus status = PurchaseStatus.purchased,
  bool acknowledged = false,
}) => GooglePlayPurchaseDetails.fromPurchase(
  PurchaseWrapper(
    orderId: 'GPA.1',
    packageName: 'br.com.geasoftware.cruzatema',
    purchaseTime: 0,
    purchaseToken: 'token',
    signature: '',
    products: [product],
    isAutoRenewing: false,
    originalJson: '{}',
    isAcknowledged: acknowledged,
    purchaseState: state,
  ),
).single..status = status;

/// An App Store purchase (no Play Billing state).
PurchaseDetails _apple(PurchaseStatus status) => PurchaseDetails(
  productID: _productId,
  verificationData: PurchaseVerificationData(
    localVerificationData: '',
    serverVerificationData: '',
    source: 'app_store',
  ),
  transactionDate: '0',
  status: status,
)..pendingCompletePurchase = true;

void main() {
  late _MockStore store;
  late StreamController<List<PurchaseDetails>> stream;
  late List<GooglePlayPurchaseDetails> pastPurchases;
  IAPError? pastError;

  setUpAll(() {
    registerFallbackValue(_apple(PurchaseStatus.purchased));
    registerFallbackValue(PurchaseParam(productDetails: _product));
  });

  setUp(() {
    store = _MockStore();
    stream = StreamController<List<PurchaseDetails>>.broadcast();
    pastPurchases = [];
    pastError = null;
    when(() => store.purchaseStream).thenAnswer((_) => stream.stream);
    when(() => store.isAvailable()).thenAnswer((_) async => true);
    when(() => store.queryProductDetails(any())).thenAnswer(
      (_) async => ProductDetailsResponse(
        productDetails: [_product],
        notFoundIDs: const [],
      ),
    );
    when(() => store.completePurchase(any())).thenAnswer((_) async {});
    when(
      () => store.buyNonConsumable(purchaseParam: any(named: 'purchaseParam')),
    ).thenAnswer((_) async => true);
    when(() => store.restorePurchases()).thenAnswer((_) async {});
  });

  tearDown(() => stream.close());

  InAppPurchaseStoreGateway android() => InAppPurchaseStoreGateway(
    store,
    productId: _productId,
    queryPastPurchases: () async => QueryPurchaseDetailsResponse(
      pastPurchases: pastPurchases,
      error: pastError,
    ),
  );

  InAppPurchaseStoreGateway ios() =>
      InAppPurchaseStoreGateway(store, productId: _productId);

  /// Delivers purchases through `purchaseStream` and collects the updates.
  Future<List<PurchaseUpdate>> deliver(
    InAppPurchaseStoreGateway service,
    List<PurchaseDetails> purchases,
  ) async {
    final updates = <PurchaseUpdate>[];
    final sub = service.updates.listen(updates.add);
    stream.add(purchases);
    await pumpEventQueue();
    await sub.cancel();
    return updates;
  }

  group('price', () {
    test('comes formatted by the store', () async {
      expect(await android().price(), r'R$ 14,90');
    });

    test('store unavailable: null', () async {
      when(() => store.isAvailable()).thenAnswer((_) async => false);
      expect(await android().price(), isNull);
    });

    test('product not registered: null', () async {
      when(() => store.queryProductDetails(any())).thenAnswer(
        (_) async => ProductDetailsResponse(
          productDetails: const [],
          notFoundIDs: const [_productId],
        ),
      );
      expect(await android().price(), isNull);
    });

    test('store error: null', () async {
      when(() => store.queryProductDetails(any())).thenThrow(Exception());
      expect(await android().price(), isNull);
    });
  });

  group('buy', () {
    test('opens a non-consumable purchase', () async {
      expect(await android().buy(), isTrue);
      final param =
          verify(
                () => store.buyNonConsumable(
                  purchaseParam: captureAny(named: 'purchaseParam'),
                ),
              ).captured.single
              as PurchaseParam;
      expect(param.productDetails.id, _productId);
    });

    test('without the product it does not open', () async {
      when(() => store.isAvailable()).thenAnswer((_) async => false);
      expect(await android().buy(), isFalse);
    });

    test('a store exception becomes false', () async {
      when(
        () =>
            store.buyNonConsumable(purchaseParam: any(named: 'purchaseParam')),
      ).thenThrow(Exception());
      expect(await android().buy(), isFalse);
    });
  });

  group('purchaseStream (Android)', () {
    test('paid: acknowledges and grants', () async {
      final purchase = _play();
      final updates = await deliver(android(), [purchase]);
      expect(updates, [isA<PurchaseGranted>()]);
      verify(() => store.completePurchase(purchase)).called(1);
    });

    test('already acknowledged: grants without acknowledging again', () async {
      final updates = await deliver(android(), [_play(acknowledged: true)]);
      expect(updates, [isA<PurchaseGranted>()]);
      verifyNever(() => store.completePurchase(any()));
    });

    test('"restored" with pending payment does not grant', () async {
      final updates = await deliver(android(), [
        _play(
          state: PurchaseStateWrapper.pending,
          status: PurchaseStatus.restored,
        ),
      ]);
      expect(updates, [isA<PurchasePending>()]);
      verifyNever(() => store.completePurchase(any()));
    });

    test('pending', () async {
      final updates = await deliver(android(), [
        _play(
          state: PurchaseStateWrapper.pending,
          status: PurchaseStatus.pending,
        ),
      ]);
      expect(updates, [isA<PurchasePending>()]);
    });

    test('canceled acknowledges nothing', () async {
      final updates = await deliver(android(), [
        _play(status: PurchaseStatus.canceled),
      ]);
      expect(updates, [isA<PurchaseCanceled>()]);
      verifyNever(() => store.completePurchase(any()));
    });

    test('error: failed', () async {
      final updates = await deliver(android(), [
        _play(status: PurchaseStatus.error),
      ]);
      expect(updates, [isA<PurchaseFailed>()]);
    });

    test('"already owned" error: checks the account and grants', () async {
      pastPurchases = [_play(acknowledged: true)];
      final updates = await deliver(android(), [
        _play(status: PurchaseStatus.error),
      ]);
      expect(updates, [isA<PurchaseGranted>()]);
    });

    // How the plugin delivers it when Play answers without the purchase.
    PurchaseDetails withoutPurchase(PurchaseStatus status) => PurchaseDetails(
      productID: '',
      verificationData: PurchaseVerificationData(
        localVerificationData: '',
        serverVerificationData: '',
        source: 'google_play',
      ),
      transactionDate: null,
      status: status,
    );

    test('canceled without the purchase (Play sheet closed)', () async {
      final updates = await deliver(android(), [
        withoutPurchase(PurchaseStatus.canceled),
      ]);
      expect(updates, [isA<PurchaseCanceled>()]);
      verifyNever(() => store.completePurchase(any()));
    });

    test('error without the purchase: failed', () async {
      final updates = await deliver(android(), [
        withoutPurchase(PurchaseStatus.error),
      ]);
      expect(updates, [isA<PurchaseFailed>()]);
    });

    test('"already owned" without the purchase: checks and grants', () async {
      pastPurchases = [_play(acknowledged: true)];
      final updates = await deliver(android(), [
        withoutPurchase(PurchaseStatus.error),
      ]);
      expect(updates, [isA<PurchaseGranted>()]);
    });

    test('other products are ignored', () async {
      final updates = await deliver(android(), [_play(product: 'outro')]);
      expect(updates, isEmpty);
    });

    test('an acknowledge failure does not block the grant', () async {
      when(() => store.completePurchase(any())).thenThrow(Exception());
      final updates = await deliver(android(), [_play()]);
      expect(updates, [isA<PurchaseGranted>()]);
    });
  });

  group('purchaseStream (iOS)', () {
    test('purchased: finishes and grants', () async {
      final purchase = _apple(PurchaseStatus.purchased);
      final updates = await deliver(ios(), [purchase]);
      expect(updates, [isA<PurchaseGranted>()]);
      verify(() => store.completePurchase(purchase)).called(1);
    });

    test('canceled and failed are finished too', () async {
      final canceled = _apple(PurchaseStatus.canceled);
      final failed = _apple(PurchaseStatus.error);
      final updates = await deliver(ios(), [canceled, failed]);
      expect(updates, [isA<PurchaseCanceled>(), isA<PurchaseFailed>()]);
      verify(() => store.completePurchase(canceled)).called(1);
      verify(() => store.completePurchase(failed)).called(1);
    });
  });

  group('check (Android)', () {
    test('no purchase: notOwned', () async {
      expect(await android().check(), Ownership.notOwned);
    });

    test('paid: owned, acknowledging if needed', () async {
      final purchase = _play();
      pastPurchases = [purchase];
      expect(await android().check(), Ownership.owned);
      verify(() => store.completePurchase(purchase)).called(1);
    });

    test('pending payment: pending', () async {
      pastPurchases = [_play(state: PurchaseStateWrapper.pending)];
      expect(await android().check(), Ownership.pending);
    });

    test('store error: unknown (does not revoke)', () async {
      pastError = IAPError(source: 'google_play', code: 'x', message: 'x');
      expect(await android().check(), Ownership.unknown);
    });

    test('exception: unknown', () async {
      final service = InAppPurchaseStoreGateway(
        store,
        productId: _productId,
        queryPastPurchases: () => throw Exception(),
      );
      expect(await service.check(), Ownership.unknown);
    });

    test('restore uses the same check', () async {
      pastPurchases = [_play(acknowledged: true)];
      expect(await android().restore(), Ownership.owned);
      verifyNever(() => store.restorePurchases());
    });
  });

  group('check (iOS)', () {
    test('the silent check asks the store nothing', () async {
      expect(await ios().check(), Ownership.unknown);
      verifyNever(() => store.restorePurchases());
    });

    test(
      'restore asks the store; the result comes through the stream',
      () async {
        expect(await ios().restore(), Ownership.unknown);
        verify(() => store.restorePurchases()).called(1);
      },
    );
  });

  test('dispose stops listening to the store', () async {
    final service = android();
    await service.dispose();
    expect(stream.hasListener, isFalse);
  });
}
