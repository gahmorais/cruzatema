import 'package:crossword_domain/crossword_domain.dart';
import 'package:test/test.dart';

void main() {
  group('ProgressKey', () {
    test('puzzle and daily keys', () {
      const own = ProgressKey.puzzle('p1');
      const daily = ProgressKey.daily('p1', '2026-12-20');
      expect(own.isDaily, isFalse);
      expect(own.day, isNull);
      expect(daily.isDaily, isTrue);
      expect(daily.day, '2026-12-20');
      expect(own, isNot(equals(daily)));
      expect(daily, equals(const ProgressKey.daily('p1', '2026-12-20')));
      expect(
        daily.hashCode,
        const ProgressKey.daily('p1', '2026-12-20').hashCode,
      );
      expect(own.toString(), 'ProgressKey(p1)');
      expect(daily.toString(), 'ProgressKey(p1 @ 2026-12-20)');
    });
  });

  group('ComputeDailyStreak', () {
    const compute = ComputeDailyStreak();
    final today = DateTime(2026, 12, 20, 23, 59);

    final cases = <String, (List<String>, DailyStreak)>{
      'nothing solved': (
        [],
        const DailyStreak(current: 0, best: 0, solvedToday: false),
      ),
      'only today': (
        ['2026-12-20'],
        const DailyStreak(current: 1, best: 1, solvedToday: true),
      ),
      'only yesterday keeps the streak alive': (
        ['2026-12-19'],
        const DailyStreak(current: 1, best: 1, solvedToday: false),
      ),
      'two days ago breaks it': (
        ['2026-12-18'],
        const DailyStreak(current: 0, best: 1, solvedToday: false),
      ),
      'three in a row up to today': (
        ['2026-12-18', '2026-12-20', '2026-12-19'],
        const DailyStreak(current: 3, best: 3, solvedToday: true),
      ),
      'three in a row up to yesterday': (
        ['2026-12-17', '2026-12-18', '2026-12-19'],
        const DailyStreak(current: 3, best: 3, solvedToday: false),
      ),
      'a gap restarts the count': (
        ['2026-12-10', '2026-12-11', '2026-12-12', '2026-12-19', '2026-12-20'],
        const DailyStreak(current: 2, best: 3, solvedToday: true),
      ),
      'duplicates count once': (
        ['2026-12-20', '2026-12-20', '2026-12-19'],
        const DailyStreak(current: 2, best: 2, solvedToday: true),
      ),
      'future days are ignored': (
        ['2026-12-20', '2026-12-21', '2026-12-22'],
        const DailyStreak(current: 1, best: 1, solvedToday: true),
      ),
    };
    for (final MapEntry(key: name, value: (days, want)) in cases.entries) {
      test(name, () => expect(compute(days, today), want));
    }

    test('crosses month and year boundaries', () {
      expect(
        compute(['2026-12-30', '2026-12-31', '2027-01-01'], DateTime(2027)),
        const DailyStreak(current: 3, best: 3, solvedToday: true),
      );
      expect(
        compute(['2028-02-28', '2028-02-29', '2028-03-01'], DateTime(2028, 3)),
        const DailyStreak(current: 3, best: 3, solvedToday: true),
      );
    });

    for (final bad in ['2026-13-01', '2026-02-30', '2026-1-1', 'ontem']) {
      test('rejects "$bad"', () {
        expect(() => compute([bad], today), throwsFormatException);
      });
    }

    test('streak value object', () {
      const a = DailyStreak(current: 1, best: 2, solvedToday: true);
      expect(
        a,
        isNot(
          equals(const DailyStreak(current: 1, best: 2, solvedToday: false)),
        ),
      );
      expect(
        a.hashCode,
        const DailyStreak(current: 1, best: 2, solvedToday: true).hashCode,
      );
      expect(a.toString(), contains('best: 2'));
    });
  });
}
