import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/catalog/application/catalog_providers.dart';
import 'package:cruzatema/features/daily/presentation/daily_card.dart';
import 'package:cruzatema/features/store/application/ad_policy.dart';
import 'package:cruzatema/features/store/application/remove_ads_controller.dart';
import 'package:cruzatema/features/store/presentation/ad_banner.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Home: the daily challenge and the themes.
class HomeScreen extends ConsumerWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(catalogProvider);
    final saved = ref.watch(savedProgressProvider).value ?? const {};
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          if (!ref.watch(removeAdsControllerProvider.select((s) => s.owned)))
            IconButton(
              tooltip: l10n.storeTitle,
              icon: const Icon(Icons.workspace_premium_outlined),
              onPressed: () => context.push('/store'),
            ),
        ],
      ),
      bottomNavigationBar: const AdBanner(AdScreen.home),
      body: switch (catalog) {
        AsyncData(:final value) when value.isEmpty => Center(
          child: Text(l10n.homeEmpty),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            const DailyCard(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                l10n.homeThemes,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final entry in value)
              _ThemeCard(
                entry: entry,
                done: entry.puzzles
                    .where(
                      (p) =>
                          PuzzleStatus.of(saved, ProgressKey.puzzle(p.id))
                              is Completed,
                    )
                    .length,
              ),
          ],
        ),
        AsyncError() => Center(child: Text(l10n.homeLoadError)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _ThemeCard extends ConsumerWidget {
  const new({required this.entry, required this.done});

  final ThemeEntry entry;
  final int done;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final total = entry.puzzles.length;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await context.push('/theme/${entry.theme.id}');
          ref.invalidate(savedProgressProvider);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.theme.name, style: text.titleLarge),
              if (entry.theme.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(entry.theme.description, style: text.bodyMedium),
                ),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: total == 0 ? 0 : done / total),
              const SizedBox(height: 4),
              Text(l10n.themeProgress(done, total), style: text.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}
