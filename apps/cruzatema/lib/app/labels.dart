import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';

/// Localized name of a puzzle format.
String formatName(AppLocalizations l10n, PuzzleFormat format) =>
    switch (format) {
      PuzzleFormat.diretas => l10n.formatDiretas,
      PuzzleFormat.americanas => l10n.formatAmericanas,
    };

/// [elapsed] as `m:ss`, or `h:mm:ss` from one hour on.
String formatElapsed(Duration elapsed) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = elapsed.inHours;
  final minutes = elapsed.inMinutes.remainder(60);
  final seconds = elapsed.inSeconds.remainder(60);
  return hours > 0
      ? '$hours:${two(minutes)}:${two(seconds)}'
      : '$minutes:${two(seconds)}';
}
