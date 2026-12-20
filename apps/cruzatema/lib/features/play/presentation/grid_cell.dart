import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/application/play_controller.dart';
import 'package:cruzatema/features/play/application/play_session.dart';
import 'package:cruzatema/features/play/application/play_state.dart';
import 'package:cruzatema/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// One square of the grid. Watches only its own [CellView], so typing a
/// letter rebuilds just the squares that changed.
class GridCell extends ConsumerWidget {
  /// Creates the square at [position] of [session].
  const new({
    required this.session,
    required this.position,
    required this.size,
    super.key,
  });

  /// Session shown.
  final PlaySession session;

  /// Square shown.
  final Position position;

  /// Side, in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = playControllerProvider(session);
    final view = ref.watch(provider.select((s) => s.value?.cellView(position)));
    if (view == null) return SizedBox.square(dimension: size);
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    final Widget content;
    final String label;
    switch (view.kind) {
      case CellKind.block:
        label = l10n.cellBlocked;
        content = ColoredBox(color: scheme.onSurface);
      case CellKind.clue:
        label = l10n.cellClue;
        content = ColoredBox(
          color: view.holdsActiveClue
              ? scheme.secondaryContainer
              : scheme.surfaceContainerHigh,
          child: CustomPaint(
            painter: _ArrowsPainter(view.arrows, scheme.onSurfaceVariant),
          ),
        );
      case CellKind.letter:
        label = l10n.cellLetter(
          position.row + 1,
          position.col + 1,
          view.letter ?? l10n.cellEmpty,
        );
        content = _LetterSquare(view: view, size: size);
    }
    return Semantics(
      label: label,
      selected: view.selected,
      button: view.kind != CellKind.block,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: view.kind == CellKind.block
            ? null
            : () => ref.read(provider.notifier).tapCell(position),
        child: SizedBox.square(
          dimension: size,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: scheme.outlineVariant, width: 0.5),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _LetterSquare extends StatelessWidget {
  const new({required this.view, required this.size});

  final CellView view;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = view.selected
        ? scheme.primary
        : view.inActiveEntry
        ? scheme.primaryContainer
        : scheme.surface;
    final letterColor = view.selected
        ? scheme.onPrimary
        : view.wrong
        ? scheme.error
        : view.revealed
        ? scheme.tertiary
        : scheme.onSurface;
    return ColoredBox(
      color: background,
      child: Stack(
        children: [
          if (view.number != null)
            Positioned(
              left: 2,
              top: 1,
              child: Text(
                '${view.number}',
                style: TextStyle(
                  fontSize: size * 0.26,
                  height: 1,
                  color: view.selected ? scheme.onPrimary : scheme.onSurface,
                ),
              ),
            ),
          if (view.letter != null)
            Center(
              child: Text(
                view.letter!,
                style: TextStyle(
                  fontSize: size * 0.58,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  color: letterColor,
                  decoration: view.wrong ? TextDecoration.lineThrough : null,
                  decorationColor: scheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Draws the arrows of a clue square, each pointing to where its answer
/// starts and the way it runs.
class _ArrowsPainter extends CustomPainter {
  new(this.arrows, this.color);

  final List<ClueArrow> arrows;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = math.max(1, size.width / 20)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    for (final arrow in arrows) {
      final (path, tip, angle) = switch (arrow) {
        ClueArrow.right => (
          [Offset(w * 0.55, h * 0.5), Offset(w * 0.92, h * 0.5)],
          Offset(w * 0.92, h * 0.5),
          0.0,
        ),
        ClueArrow.down => (
          [Offset(w * 0.5, h * 0.55), Offset(w * 0.5, h * 0.92)],
          Offset(w * 0.5, h * 0.92),
          math.pi / 2,
        ),
        ClueArrow.downThenRight => (
          [
            Offset(w * 0.25, h * 0.6),
            Offset(w * 0.25, h * 0.88),
            Offset(w * 0.6, h * 0.88),
          ],
          Offset(w * 0.6, h * 0.88),
          0.0,
        ),
        ClueArrow.rightThenDown => (
          [
            Offset(w * 0.6, h * 0.25),
            Offset(w * 0.88, h * 0.25),
            Offset(w * 0.88, h * 0.6),
          ],
          Offset(w * 0.88, h * 0.6),
          math.pi / 2,
        ),
      };
      canvas.drawPoints(PointMode.polygon, path, paint);
      final head = w * 0.12;
      for (final side in [-1, 1]) {
        final a = angle + math.pi + side * math.pi / 5;
        canvas.drawLine(
          tip,
          tip + Offset(math.cos(a) * head, math.sin(a) * head),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ArrowsPainter old) =>
      old.color != color || old.arrows.length != arrows.length;
}
