import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_screen.g.dart';

/// Themes with their puzzles, in display order.
@riverpod
Future<List<(PuzzleTheme, List<PuzzleSummary>)>> catalog(Ref ref) async {
  final repository = ref.watch(puzzleRepositoryProvider);
  return [
    for (final theme in await repository.themes())
      (theme, await repository.puzzlesOf(theme.id)),
  ];
}

/// Provisional home: every puzzle grouped by theme. Replaced by the real
/// catalog and daily challenge in phase F6.
class HomeScreen extends ConsumerWidget {
  /// Creates the screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(catalogProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: switch (catalog) {
        AsyncData(:final value) when value.isEmpty => Center(
          child: Text(l10n.homeEmpty),
        ),
        AsyncData(:final value) => ListView(
          children: [
            for (final (theme, puzzles) in value) ...[
              ListTile(
                title: Text(
                  theme.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(theme.description),
              ),
              for (final (i, puzzle) in puzzles.indexed)
                ListTile(
                  title: Text(l10n.puzzleTitle(i + 1)),
                  subtitle: Text(
                    l10n.puzzleSubtitle(
                      formatName(l10n, puzzle.format),
                      puzzle.difficulty,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/play/${puzzle.id}'),
                ),
            ],
          ],
        ),
        AsyncError() => Center(child: Text(l10n.homeLoadError)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Localized name of a puzzle format.
String formatName(AppLocalizations l10n, PuzzleFormat format) =>
    switch (format) {
      PuzzleFormat.diretas => l10n.formatDiretas,
      PuzzleFormat.americanas => l10n.formatAmericanas,
    };
