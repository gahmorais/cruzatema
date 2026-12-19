import 'dart:io';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:test/test.dart';

/// Shared with the Go generator: both must produce the same output.
final _vectors = File('../../schema/normalization-vectors.tsv');

void main() {
  final lines = _vectors
      .readAsLinesSync()
      .where((line) => !line.startsWith('#'))
      .toList();

  test('vector file is not empty', () {
    expect(lines.length, greaterThan(20));
  });

  for (final (i, line) in lines.indexed) {
    final [input, expected] = line.split('\t');
    test('vector ${i + 1}: "$input" -> "$expected"', () {
      expect(
        NormalizedAnswer.tryNormalize(input),
        expected.isEmpty ? isNull : expected,
      );
    });
  }
}
