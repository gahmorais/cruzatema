import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/infrastructure/database/app_database.dart';
import 'package:cruzatema/features/play/infrastructure/progress_codec.dart';
import 'package:drift/drift.dart';

/// [ProgressRepository] stored in the app's SQLite database.
final class DriftProgressRepository implements ProgressRepository {
  /// Creates the repository over [_db]; [_now] stamps each save.
  new(this._db, this._now);

  final AppDatabase _db;
  final Clock _now;

  @override
  Future<PuzzleProgress?> load(String puzzleId) async {
    final row = await (_db.select(
      _db.progressEntries,
    )..where((t) => t.puzzleId.equals(puzzleId))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(PuzzleProgress progress) => _db
      .into(_db.progressEntries)
      .insertOnConflictUpdate(
        ProgressEntriesCompanion.insert(
          puzzleId: progress.puzzleId,
          filled: ProgressCodec.encodeLetters(progress.filled),
          revealed: ProgressCodec.encodePositions(progress.revealed),
          wrong: ProgressCodec.encodePositions(progress.wrong),
          hintsUsed: progress.hintsUsed,
          elapsedMs: progress.elapsed.inMilliseconds,
          completedAt: Value(progress.completedAt),
          updatedAt: _now.now(),
        ),
      );

  @override
  Future<List<PuzzleProgress>> all() async {
    final rows = await (_db.select(
      _db.progressEntries,
    )..orderBy([(t) => OrderingTerm.asc(t.puzzleId)])).get();
    return rows.map(_toDomain).toList();
  }

  static PuzzleProgress _toDomain(ProgressRow row) => PuzzleProgress(
    puzzleId: row.puzzleId,
    filled: ProgressCodec.decodeLetters(row.filled),
    revealed: ProgressCodec.decodePositions(row.revealed),
    wrong: ProgressCodec.decodePositions(row.wrong),
    hintsUsed: row.hintsUsed,
    elapsed: Duration(milliseconds: row.elapsedMs),
    completedAt: row.completedAt,
  );
}
