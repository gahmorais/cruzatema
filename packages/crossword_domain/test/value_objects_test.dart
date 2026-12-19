import 'package:crossword_domain/crossword_domain.dart';
import 'package:test/test.dart';

void main() {
  group('Direction', () {
    test('deltas and other', () {
      expect(Direction.across.rowDelta, 0);
      expect(Direction.across.colDelta, 1);
      expect(Direction.down.rowDelta, 1);
      expect(Direction.down.colDelta, 0);
      expect(Direction.across.other, Direction.down);
      expect(Direction.down.other, Direction.across);
    });
  });

  group('Position', () {
    test('steps along a direction', () {
      const p = Position(2, 3);
      expect(p.step(Direction.across), const Position(2, 4));
      expect(p.step(Direction.down, 2), const Position(4, 3));
      expect(p.step(Direction.across, -1), const Position(2, 2));
    });

    test('value equality, hash and toString', () {
      expect(const Position(1, 2), equals(const Position(1, 2)));
      expect(const Position(1, 2), isNot(equals(const Position(2, 1))));
      expect(
        const Position(1, 2).hashCode,
        equals(const Position(1, 2).hashCode),
      );
      expect(const Position(1, 2).toString(), 'Position(1, 2)');
    });

    test('orders row by row, then column', () {
      final sorted = [
        const Position(1, 0),
        const Position(0, 2),
        const Position(0, 1),
      ]..sort((a, b) => a.compareTo(b));
      expect(sorted, const [Position(0, 1), Position(0, 2), Position(1, 0)]);
    });
  });

  group('NormalizedAnswer', () {
    final cases = {
      'Recife': 'RECIFE',
      'São Paulo': 'SAOPAULO',
      'açaí': 'ACAI',
      'Pão-de-queijo': 'PAODEQUEIJO',
      "pau-d'arco": 'PAUDARCO',
      'olho d’água': 'OLHODAGUA',
      ' Maçã ': 'MACA',
      'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ': 'AAAAAEEEEIIIIOOOOOUUUUCN',
      'jabuticaba': 'JABUTICABA',
    };
    for (final MapEntry(key: raw, value: expected) in cases.entries) {
      test('normalizes "$raw" to $expected', () {
        expect(NormalizedAnswer(raw).value, expected);
        expect(NormalizedAnswer.tryNormalize(raw), expected);
      });
    }

    for (final invalid in ['', '   ', '-', 'R2D2', 'café!', 'ñandú?', 'αβ']) {
      test('rejects "$invalid"', () {
        expect(NormalizedAnswer.tryNormalize(invalid), isNull);
        expect(() => NormalizedAnswer(invalid), throwsFormatException);
      });
    }

    test('length, letterAt, equality and toString', () {
      final a = NormalizedAnswer('Pé');
      expect(a.length, 2);
      expect(a.letterAt(1), 'E');
      expect(a, equals(NormalizedAnswer('PE')));
      expect(a.hashCode, NormalizedAnswer('pe').hashCode);
      expect(a.toString(), 'PE');
    });

    test('normalizeLetter accepts exactly one letter', () {
      expect(NormalizedAnswer.normalizeLetter('ç'), 'C');
      expect(NormalizedAnswer.normalizeLetter('a'), 'A');
      expect(NormalizedAnswer.normalizeLetter('Ã'), 'A');
      expect(NormalizedAnswer.normalizeLetter('ab'), isNull);
      expect(NormalizedAnswer.normalizeLetter(''), isNull);
      expect(NormalizedAnswer.normalizeLetter(' '), isNull);
      expect(NormalizedAnswer.normalizeLetter('-'), isNull);
      expect(NormalizedAnswer.normalizeLetter('1'), isNull);
    });
  });

  group('fnv1a32', () {
    // Reference vectors of 32-bit FNV-1a.
    final vectors = {'': 0x811c9dc5, 'a': 0xe40c292c, 'foobar': 0xbf9cf968};
    for (final MapEntry(key: input, value: expected) in vectors.entries) {
      test('hashes "$input"', () => expect(fnv1a32(input), expected));
    }

    test('stays in 32 bits', () {
      expect(fnv1a32('2026-12-19'), inInclusiveRange(0, 0xffffffff));
    });
  });
}
