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

  static const _accents = {
    'A': 'ÁÀÂÃÄáàâãä',
    'E': 'ÉÈÊËéèêë',
    'I': 'ÍÌÎÏíìîï',
    'O': 'ÓÒÔÕÖóòôõö',
    'U': 'ÚÙÛÜúùûü',
    'C': 'Çç',
    'N': 'Ññ',
  };

  static final Map<String, String> _foldMap = {
    for (final MapEntry(key: base, value: variants) in _accents.entries)
      for (final variant in variants.split('')) variant: base,
  };

  static const _ignored = {' ', '-', "'", '’'};

  static final _upper = RegExp(r'^[A-Z]$');
  static final _lower = RegExp(r'^[a-z]$');

  /// Normalizes [raw], or returns `null` if it is empty after normalization
  /// or has a character outside ASCII letters, the Portuguese accented
  /// letters and the ignored separators.
  ///
  /// Uses an explicit table instead of `toUpperCase`, so that the result is
  /// the same in the Go generator (`ß`, for example, is invalid in both).
  /// The shared vectors live in `schema/normalization-vectors.tsv`.
  static String? tryNormalize(String raw) {
    final buffer = StringBuffer();
    for (final char in raw.trim().split('')) {
      if (_ignored.contains(char)) continue;
      if (_upper.hasMatch(char)) {
        buffer.write(char);
      } else if (_lower.hasMatch(char)) {
        buffer.write(char.toUpperCase());
      } else {
        final folded = _foldMap[char];
        if (folded == null) return null;
        buffer.write(folded);
      }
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
