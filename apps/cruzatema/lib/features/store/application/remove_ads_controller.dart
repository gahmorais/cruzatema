import 'dart:async';

import 'package:cruzatema/app/monetization.dart';
import 'package:cruzatema/features/store/application/remove_ads_state.dart';
import 'package:monetization/monetization.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'remove_ads_controller.g.dart';

/// "Remove ads" (ported from Retro 99): saves the purchase, turns the
/// [AdsGateway] off and on, and checks the store on every launch.
///
/// The saved state holds until the store answers, so a buyer opening the
/// app offline sees no ads. If the store says the account lacks the
/// purchase (for example, after a refund), ads come back.
///
/// The app keeps this provider alive from the first frame, before ads
/// start, so AdMob does not even initialize when the purchase exists.
@Riverpod(keepAlive: true)
class RemoveAdsController extends _$RemoveAdsController {
  @override
  RemoveAdsState build() {
    final owned = ref.watch(initialAdsRemovedProvider);
    // Only turns ads off: ads disabled for another reason (for example, a
    // release without ad ids) must not be turned back on here.
    if (owned) _applyToAds(owned: true);
    final subscription = ref
        .watch(storeGatewayProvider)
        .updates
        .listen(_onUpdate);
    ref.onDispose(subscription.cancel);
    // State only changes after the first await, outside build.
    unawaited(_refresh());
    return RemoveAdsState(owned: owned);
  }

  StoreGateway get _store => ref.read(storeGatewayProvider);

  Future<void> _refresh() async {
    final price = await _store.price();
    if (!ref.mounted) return;
    state = state.copyWith(price: price, priceLoaded: true);
    final ownership = await _store.check();
    if (!ref.mounted) return;
    _applyOwnership(ownership, fromRestore: false);
  }

  /// Opens the store's payment sheet.
  Future<void> buy() async {
    if (!state.canBuy) return;
    state = state.copyWith(status: RemoveAdsStatus.buying);
    final opened = await _store.buy();
    if (!ref.mounted) return;
    if (!opened && state.status == RemoveAdsStatus.buying) {
      state = state.copyWith(status: RemoveAdsStatus.failed);
    }
  }

  /// "Restore purchases".
  Future<void> restore() async {
    if (state.owned || state.busy) return;
    state = state.copyWith(status: RemoveAdsStatus.restoring);
    final ownership = await _store.restore();
    if (!ref.mounted) return;
    _applyOwnership(ownership, fromRestore: true);
  }

  void _onUpdate(PurchaseUpdate update) {
    if (!ref.mounted) return;
    switch (update) {
      case PurchaseGranted():
        _grant();
      case PurchasePending():
        if (!state.owned) {
          state = state.copyWith(status: RemoveAdsStatus.pending);
        }
      case PurchaseFailed():
        if (!state.owned) {
          state = state.copyWith(status: RemoveAdsStatus.failed);
        }
      case PurchaseCanceled():
        if (state.status == RemoveAdsStatus.buying) {
          state = state.copyWith(status: RemoveAdsStatus.idle);
        }
    }
  }

  void _applyOwnership(Ownership ownership, {required bool fromRestore}) {
    switch (ownership) {
      case Ownership.owned:
        _grant();
      case Ownership.pending:
        state = state.copyWith(status: RemoveAdsStatus.pending);
      case Ownership.notOwned:
        if (state.owned) _setOwned(owned: false);
        state = state.copyWith(
          status: fromRestore ? RemoveAdsStatus.notFound : null,
        );
      case Ownership.unknown:
        if (fromRestore) state = state.copyWith(status: RemoveAdsStatus.idle);
    }
  }

  void _grant() {
    if (!state.owned) _setOwned(owned: true);
    state = state.copyWith(status: RemoveAdsStatus.idle);
  }

  void _setOwned({required bool owned}) {
    unawaited(
      ref
          .read(entitlementStoreProvider)
          .setOwned(removeAdsProductId, owned: owned),
    );
    _applyToAds(owned: owned);
    state = state.copyWith(owned: owned);
  }

  void _applyToAds({required bool owned}) =>
      ref.read(adsGatewayProvider).enabled = !owned;
}
