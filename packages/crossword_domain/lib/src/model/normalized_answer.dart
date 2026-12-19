import 'package:meta/meta.dart';

/// An answer as stored in the grid: uppercase `A`–`Z` only, no accents,
/// spaces, hyphens or apostrophes (`Ç`→`C`, `Ã`→`A`, `São Paulo`→`SAOPAULO`).
///
/// Must match the normalization of `tools/crossword-gen` exactly.
@immutable
final class NormalizedAnswer {
  /// Normalizes [raw]; throws a [FormatException] if the result is empty or
  /// [raw] has characters that cannot be normalized to `A`–`Z`.
  factory(String raw) {
    final value = tryNormalize(raw);
    if (value == null) {
      throw FormatException('Cannot normalize answer', raw);
    }
    return NormalizedAnswer._(value);
  }

  const new _(this.value);

  /// The normalized text, for example `SAOPAULO`.
  final String value;

  /// Number of letters.
  int get length => value.length;

  /// The letter at [index].
  String letterAt(int index) => value[index];

  static const _foldMap = {
    'Á': 'A', 'À': 'A', 'Â': 'A', 'Ã': 'A', 'Ä': 'A', //
    'É': 'E', 'È': 'E', 'Ê': 'E', 'Ë': 'E', //
    'Í': 'I', 'Ì': 'I', 'Î': 'I', 'Ï': 'I', //
    'Ó': 'O', 'Ò': 'O', 'Ô': 'O', 'Õ': 'O', 'Ö': 'O', //
    'Ú': 'U', 'Ù': 'U', 'Û': 'U', 'Ü': 'U', //
    'Ç': 'C', 'Ñ': 'N',
  };

  static const _ignored = {' ', '-', "'", '’'};

  static final _letter = RegExp(r'^[A-Z]$');

  /// Normalizes [raw], or returns `null` if it is empty after normalization
  /// or has a character outside letters, accents and ignored separators.
  static String? tryNormalize(String raw) {
    final buffer = StringBuffer();
    for (final char in raw.trim().toUpperCase().split('')) {
      if (_ignored.contains(char)) continue;
      final folded = _foldMap[char] ?? char;
      if (!_letter.hasMatch(folded)) return null;
      buffer.write(folded);
    }
    return buffer.isEmpty ? null : buffer.toString();
  }

  /// Normalizes one typed letter (`ç`→`C`), or returns `null` if [input] is
  /// not exactly one letter.
  static String? normalizeLetter(String input) {
    if (input.length != 1 || _ignored.contains(input)) return null;
    return tryNormalize(input);
  }

  @override
  bool operator ==(Object other) =>
      other is NormalizedAnswer && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
