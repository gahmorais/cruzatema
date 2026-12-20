import 'package:cruzatema/app/monetization.dart';
import 'package:cruzatema/features/store/application/ad_coordinator.dart';
import 'package:cruzatema/features/store/application/ad_policy.dart';
import 'package:cruzatema/features/store/application/remove_ads_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Banner slot for [screen], following the ad policy. Takes no space when
/// there is no banner (policy, "remove ads" or nothing loaded).
class AdBanner extends ConsumerWidget {
  /// Creates the slot.
  const new(this.screen, {super.key});

  /// Screen the slot is on.
  final AdScreen screen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = ref.watch(removeAdsControllerProvider.select((s) => s.owned));
    final policy = ref.watch(adCoordinatorProvider).policy;
    if (owned || !policy.allowsBannerOn(screen)) {
      return const SizedBox.shrink();
    }
    final banner = ref.watch(adsGatewayProvider).bannerSlot(context);
    if (banner == null) return const SizedBox.shrink();
    return SafeArea(top: false, child: banner);
  }
}
