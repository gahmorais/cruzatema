import 'package:crossword_domain/src/usecases/get_daily_puzzle.dart';
import 'package:meta/meta.dart';

/// Consecutive days of solved daily challenges.
@immutable
final class DailyStreak {
  /// Creates a streak.
  const new({
    required this.current,
    required this.best,
    required this.solvedToday,
  });

  /// Days in a row up to today, or up to yesterday if today is not solved
  /// yet (the streak is still alive until the day ends).
  final int current;

  /// Longest run ever.
  final int best;

  /// Whether today's challenge is solved.
  final bool solvedToday;

  @override
  bool operator ==(Object other) =>
      other is DailyStreak &&
      other.current == current &&
      other.best == best &&
      other.solvedToday == solvedToday;

  @override
  int get hashCode => Object.hash(current, best, solvedToday);

  @override
  String toString() =>
      'DailyStreak(current: $current, best: $best, today: $solvedToday)';
}

/// Computes the daily streak from the days whose challenge was solved.
final class ComputeDailyStreak {
  /// Creates the use case.
  const new();

  /// [solvedDays] are local days as `YYYY-MM-DD` (see
  /// `GetDailyPuzzle.dateKey`); [today] is the current local date. Days
  /// after today are ignored. Throws a [FormatException] for a bad day.
  DailyStreak call(Iterable<String> solvedDays, DateTime today) {
    final todayKey = GetDailyPuzzle.dateKey(today);
    final days = {
      for (final d in solvedDays) _parse(d),
    }.where((d) => !d.isAfter(_parse(todayKey))).toList()..sort();

    var best = 0;
    var run = 0;
    DateTime? previous;
    for (final day in days) {
      run = previous != null && _next(previous) == day ? run + 1 : 1;
      best = run > best ? run : best;
      previous = day;
    }

    final solvedToday = days.isNotEmpty && days.last == _parse(todayKey);
    final yesterday = _parse(todayKey).subtract(const Duration(days: 1));
    final alive = days.isNotEmpty && (solvedToday || days.last == yesterday);
    return DailyStreak(
      current: alive ? run : 0,
      best: best,
      solvedToday: solvedToday,
    );
  }

  /// Days are compared in UTC so daylight-saving changes never make two
  /// consecutive dates more or less than one day apart.
  static DateTime _parse(String key) {
    final match = _key.firstMatch(key);
    if (match == null) throw FormatException('Bad day', key);
    final date = DateTime.utc(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    if (GetDailyPuzzle.dateKey(date) != key) {
      throw FormatException('Bad day', key);
    }
    return date;
  }

  static DateTime _next(DateTime day) => day.add(const Duration(days: 1));

  static final _key = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
}
