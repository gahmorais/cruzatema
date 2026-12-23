import 'dart:convert';

import 'package:crossword_domain/crossword_domain.dart';

/// Encodes the grid state of a [PuzzleProgress] as JSON text and back.
///
/// Squares are written as `"row,col"`. Keys are sorted, so the same state
/// always gives the same text.
abstract final class ProgressCodec {
  /// Letters by square: `{"0,1": "A"}`.
  static String encodeLetters(Map<Position, String> letters) {
    final entries = letters.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return jsonEncode({for (final e in entries) _key(e.key): e.value});
  }

  /// Squares: `["0,1", "2,3"]`.
  static String encodePositions(Set<Position> positions) =>
      jsonEncode([for (final p in positions.toList()..sort(_compare)) _key(p)]);

  /// Reads [encodeLetters] output; throws a [FormatException] if invalid.
  static Map<Position, String> decodeLetters(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, Object?>) {
      throw FormatException('Expected an object of letters', json);
    }
    final letters = <Position, String>{};
    for (final MapEntry(:key, :value) in decoded.entries) {
      if (value is! String || value.length != 1) {
        throw FormatException('Bad letter for $key', json);
      }
      letters[_position(key)] = value;
    }
    return letters;
  }

  /// Reads [encodePositions] output; throws a [FormatException] if invalid.
  static Set<Position> decodePositions(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! List<Object?>) {
      throw FormatException('Expected a list of squares', json);
    }
    final positions = <Position>{};
    for (final item in decoded) {
      if (item is! String) throw FormatException('Bad square $item', json);
      positions.add(_position(item));
    }
    return positions;
  }

  static int _compare(Position a, Position b) => a.compareTo(b);

  static String _key(Position p) => '${p.row},${p.col}';

  static Position _position(String key) {
    final parts = key.split(',');
    final row = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final col = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (row == null || col == null || row < 0 || col < 0) {
      throw FormatException('Bad square key', key);
    }
    return Position(row, col);
  }
}
