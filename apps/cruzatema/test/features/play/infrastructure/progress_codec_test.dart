import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/features/play/infrastructure/progress_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('letters round-trip with sorted keys', () {
    final letters = {const Position(2, 0): 'U', const Position(0, 1): 'A'};
    final json = ProgressCodec.encodeLetters(letters);
    expect(json, '{"0,1":"A","2,0":"U"}');
    expect(ProgressCodec.decodeLetters(json), letters);
    expect(ProgressCodec.encodeLetters({}), '{}');
  });

  test('squares round-trip in row order', () {
    final squares = {const Position(1, 1), const Position(0, 3)};
    final json = ProgressCodec.encodePositions(squares);
    expect(json, '["0,3","1,1"]');
    expect(ProgressCodec.decodePositions(json), squares);
  });

  final badLetters = [
    '[]',
    '{"0,0":"AB"}',
    '{"0,0":1}',
    '{"x,0":"A"}',
    '{"0":"A"}',
    '{"-1,0":"A"}',
  ];
  for (final json in badLetters) {
    test('rejects letters $json', () {
      expect(() => ProgressCodec.decodeLetters(json), throwsFormatException);
    });
  }

  final badSquares = ['{}', '[1]', '["0,0,0"]', '["a,b"]'];
  for (final json in badSquares) {
    test('rejects squares $json', () {
      expect(() => ProgressCodec.decodePositions(json), throwsFormatException);
    });
  }
}
