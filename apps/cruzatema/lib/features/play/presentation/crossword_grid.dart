import 'dart:math' as math;

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/application/play_session.dart';
import 'package:cruzatema/features/play/presentation/grid_cell.dart';
import 'package:material_ui/material_ui.dart';

/// The grid, scaled to fit the space available.
class CrosswordGrid extends StatelessWidget {
  /// Creates the grid of [session], [width] x [height] squares.
  const new({
    required this.session,
    required this.width,
    required this.height,
    super.key,
  });

  /// Session shown.
  final PlaySession session;

  /// Columns.
  final int width;

  /// Rows.
  final int height;

  /// Largest square side, so small grids do not look oversized.
  static const maxCellSize = 56.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math
            .min(
              maxCellSize,
              math.min(
                constraints.maxWidth / width,
                constraints.maxHeight / height,
              ),
            )
            .floorToDouble();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var row = 0; row < height; row++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var col = 0; col < width; col++)
                    GridCell(
                      key: ValueKey('cell-$row-$col'),
                      session: session,
                      position: Position(row, col),
                      size: size,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}
