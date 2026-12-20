import 'package:cruzatema/app/labels.dart';
import 'package:cruzatema/features/catalog/application/catalog_providers.dart';
import 'package:cruzatema/features/daily/application/daily_challenge.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Today's challenge on the home screen: date, puzzle, streak and a button.
class DailyCard extends ConsumerWidget {
  /// Creates the card.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final challenge = ref.watch(dailyChallengeProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: switch (challenge) {
          AsyncData(:final value) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.dailyTitle,
                style: text.titleLarge?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
              Text(
                _subtitle(l10n, value),
                style: text.bodyMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.local_fire_department,
                    color: scheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      l10n.dailyStreak(value.streak.current),
                      key: const ValueKey('daily-streak'),
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  if (value.streak.best > 1)
                    Text(
                      l10n.dailyBest(value.streak.best),
                      style: text.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: switch (value.status) {
                  Completed() => Chip(
                    avatar: const Icon(Icons.check_circle),
                    label: Text(l10n.dailySolved),
                  ),
                  InProgress() => FilledButton(
                    onPressed: () => _open(context, ref),
                    child: Text(l10n.dailyContinue),
                  ),
                  NotStarted() => FilledButton(
                    onPressed: () => _open(context, ref),
                    child: Text(l10n.dailyPlay),
                  ),
                },
              ),
            ],
          ),
          AsyncError() => Text(l10n.dailyUnavailable),
          _ => const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          ),
        },
      ),
    );
  }

  static String _subtitle(AppLocalizations l10n, DailyChallenge challenge) {
    final date = DateFormat.MMMMEEEEd(l10n.localeName).format(challenge.date);
    final puzzle = l10n.puzzleSubtitle(
      formatName(l10n, challenge.puzzle.format),
      challenge.puzzle.difficulty,
    );
    return '$date · $puzzle';
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    await context.push('/daily');
    ref.invalidate(savedProgressProvider);
  }
}
