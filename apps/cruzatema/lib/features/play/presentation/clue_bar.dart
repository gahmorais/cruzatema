import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/application/play_controller.dart';
import 'package:cruzatema/features/play/application/play_session.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the clue of the active entry. Arrows move between entries;
/// tapping the clue switches direction.
class ClueBar extends ConsumerWidget {
  /// Creates the bar for [session].
  const new({required this.session, super.key});

  /// Session shown.
  final PlaySession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = playControllerProvider(session);
    final info = ref.watch(
      provider.select((s) {
        final state = s.value;
        if (state == null) return null;
        final entry = state.activeEntry;
        return (
          entry.clue,
          entry.direction,
          state.puzzle.format == PuzzleFormat.americanas
              ? state.puzzle.numberAt(entry.start)
              : null,
        );
      }),
    );
    if (info == null) return const SizedBox.shrink();
    final (clue, direction, number) = info;
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final controller = ref.read(provider.notifier);
    final directionName = direction == Direction.across
        ? l10n.playAcross
        : l10n.playDown;

    return Material(
      color: scheme.primaryContainer,
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.playPreviousClue,
            icon: const Icon(Icons.chevron_left),
            onPressed: () => controller.moveToEntry(backwards: true),
          ),
          Expanded(
            child: InkWell(
              onTap: controller.toggleDirection,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      number == null ? directionName : '$number $directionName',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: scheme.onPrimaryContainer),
                    ),
                    Text(
                      clue,
                      key: const ValueKey('active-clue'),
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: scheme.onPrimaryContainer),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.playNextClue,
            icon: const Icon(Icons.chevron_right),
            onPressed: controller.moveToEntry,
          ),
        ],
      ),
    );
  }
}
