import 'package:cruzatema/app/monetization.dart';
import 'package:cruzatema/features/store/application/app_hint_policy.dart';
import 'package:cruzatema/features/store/application/remove_ads_controller.dart';
import 'package:cruzatema/features/store/application/remove_ads_state.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'store_screen.g.dart';

/// Whether the privacy options entry must be shown (regions that require
/// it, such as the EU).
@riverpod
Future<bool> privacyOptionsRequired(Ref ref) =>
    ref.watch(consentServiceProvider).isPrivacyOptionsRequired();

/// "Remove ads" purchase, "restore purchases" (required by Apple) and
/// privacy options.
class StoreScreen extends ConsumerWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(removeAdsControllerProvider);
    final controller = ref.read(removeAdsControllerProvider.notifier);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final privacy = ref.watch(privacyOptionsRequiredProvider).value ?? false;

    final message = switch (state) {
      RemoveAdsState(owned: true) => l10n.storeOwned,
      RemoveAdsState(status: RemoveAdsStatus.pending) => l10n.storePending,
      RemoveAdsState(status: RemoveAdsStatus.failed) => l10n.storeFailed,
      RemoveAdsState(status: RemoveAdsStatus.notFound) => l10n.storeNotFound,
      RemoveAdsState(priceLoaded: true, price: null) => l10n.storeUnavailable,
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.storeTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.storeHeadline, style: text.headlineSmall),
          const SizedBox(height: 16),
          for (final benefit in [
            l10n.storeBenefitNoAds,
            l10n.storeBenefitHints(dailyFreeHints),
            l10n.storeBenefitOnce,
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.check_circle, color: scheme.primary),
              title: Text(benefit),
            ),
          const SizedBox(height: 16),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                message,
                key: const ValueKey('store-message'),
                style: text.bodyLarge,
              ),
            ),
          if (!state.owned)
            FilledButton(
              onPressed: state.canBuy ? controller.buy : null,
              child: state.busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.storeBuy(state.price ?? '…')),
            ),
          const SizedBox(height: 8),
          if (!state.owned)
            TextButton(
              onPressed: state.busy ? null : controller.restore,
              child: Text(l10n.storeRestore),
            ),
          if (privacy) ...[
            const Divider(height: 32),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l10n.storePrivacy),
              onTap: () =>
                  ref.read(consentServiceProvider).showPrivacyOptions(),
            ),
          ],
        ],
      ),
    );
  }
}
