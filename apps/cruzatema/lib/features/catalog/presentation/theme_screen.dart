import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/labels.dart';
import 'package:cruzatema/features/catalog/application/catalog_providers.dart';
import 'package:cruzatema/features/catalog/presentation/status_label.dart';
import 'package:cruzatema/features/store/application/ad_policy.dart';
import 'package:cruzatema/features/store/presentation/ad_banner.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The puzzles of one theme, grouped by difficulty, with their status.
class ThemeScreen extends ConsumerWidget {
  /// Creates the screen for [themeId].
  const new({required this.themeId, super.key});

  /// Theme shown.
  final String themeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entry = ref.watch(
      catalogProvider.select(
        (c) => c.whenData(
          (themes) => themes.where((e) => e.theme.id == themeId).firstOrNull,
        ),
      ),
    );
    final saved = ref.watch(savedProgressProvider).value ?? const {};
    return Scaffold(
      appBar: AppBar(title: Text(entry.value?.theme.name ?? '')),
      bottomNavigationBar: const AdBanner(AdScreen.theme),
      body: switch (entry) {
        AsyncData(value: final ThemeEntry entry) => ListView(
          children: [
            for (
              var difficulty = Puzzle.minDifficulty;
              difficulty <= Puzzle.maxDifficulty;
              difficulty++
            )
              ..._group(context, ref, entry, saved, difficulty),
          ],
        ),
        AsyncData() || AsyncError() => Center(child: Text(l10n.homeLoadError)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  List<Widget> _group(
    BuildContext context,
    WidgetRef ref,
    ThemeEntry entry,
    Map<ProgressKey, PuzzleProgress> saved,
    int difficulty,
  ) {
    final l10n = AppLocalizations.of(context);
    final puzzles = [
      for (final (i, p) in entry.puzzles.indexed)
        if (p.difficulty == difficulty) (number: i + 1, puzzle: p),
    ];
    if (puzzles.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          l10n.difficultyName(difficulty),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      for (final (:number, :puzzle) in puzzles)
        ListTile(
          title: Text(l10n.puzzleTitle(number)),
          subtitle: Text(formatName(l10n, puzzle.format)),
          trailing: StatusLabel(
            PuzzleStatus.of(saved, ProgressKey.puzzle(puzzle.id)),
          ),
          onTap: () async {
            await context.push('/play/${puzzle.id}');
            ref.invalidate(savedProgressProvider);
          },
        ),
    ];
  }
}
