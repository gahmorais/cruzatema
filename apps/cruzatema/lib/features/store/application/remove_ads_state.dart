import 'package:meta/meta.dart';

/// Where the "remove ads" purchase flow is.
enum RemoveAdsStatus {
  /// Nothing happening.
  idle,

  /// The store's payment sheet is open.
  buying,

  /// "Restore purchases" is running.
  restoring,

  /// Bought, but payment not approved yet (for example, boleto).
  pending,

  /// The purchase failed.
  failed,

  /// "Restore purchases" found no purchase on this account.
  notFound,
}

/// State of "remove ads" for the UI.
@immutable
final class RemoveAdsState {
  /// Creates a state.
  const new({
    required this.owned,
    this.price,
    this.priceLoaded = false,
    this.status = RemoveAdsStatus.idle,
  });

  /// Bought and confirmed: no ads, free daily hints.
  final bool owned;

  /// Price formatted by the store; `null` with [priceLoaded] = unavailable.
  final String? price;

  /// Whether the store answered the price query.
  final bool priceLoaded;

  /// Current step.
  final RemoveAdsStatus status;

  /// Whether a store operation is running.
  bool get busy =>
      status == RemoveAdsStatus.buying || status == RemoveAdsStatus.restoring;

  /// Whether the buy button is enabled.
  bool get canBuy => !owned && !busy && price != null;

  /// Returns a copy with the given fields replaced.
  RemoveAdsState copyWith({
    bool? owned,
    String? price,
    bool? priceLoaded,
    RemoveAdsStatus? status,
  }) => RemoveAdsState(
    owned: owned ?? this.owned,
    price: price ?? this.price,
    priceLoaded: priceLoaded ?? this.priceLoaded,
    status: status ?? this.status,
  );

  @override
  bool operator ==(Object other) =>
      other is RemoveAdsState &&
      owned == other.owned &&
      price == other.price &&
      priceLoaded == other.priceLoaded &&
      status == other.status;

  @override
  int get hashCode => Object.hash(owned, price, priceLoaded, status);
}
