import 'package:cruzatema/app/labels.dart';
import 'package:cruzatema/features/catalog/application/catalog_providers.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Icon and text for a [PuzzleStatus], shown at the end of a list item.
class StatusLabel extends StatelessWidget {
  /// Creates the label.
  const new(this.status, {super.key});

  /// Status shown.
  final PuzzleStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textStyle = Theme.of(context).textTheme.labelMedium;
    return switch (status) {
      NotStarted() => const Icon(Icons.chevron_right),
      InProgress() => Text(
        l10n.statusInProgress,
        style: textStyle?.copyWith(color: scheme.primary),
      ),
      Completed(:final elapsed) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle, color: scheme.primary, size: 20),
          const SizedBox(width: 4),
          Text(l10n.statusCompleted(formatElapsed(elapsed)), style: textStyle),
        ],
      ),
    };
  }
}
