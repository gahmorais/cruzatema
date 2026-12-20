import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Saved progress, one row per started puzzle.
///
/// Grid state (letters, revealed and wrong squares) is stored as JSON text:
/// it is always read and written as a whole and never queried.
@DataClassName('ProgressRow')
class ProgressEntries extends Table {
  /// Puzzle id.
  TextColumn get puzzleId => text()();

  /// Letters by square, as JSON (`{"row,col": "A"}`).
  TextColumn get filled => text()();

  /// Revealed squares, as JSON (`["row,col"]`).
  TextColumn get revealed => text()();

  /// Squares marked wrong by the last check, as JSON (`["row,col"]`).
  TextColumn get wrong => text()();

  /// Hints used.
  IntColumn get hintsUsed => integer()();

  /// Play time, in milliseconds.
  IntColumn get elapsedMs => integer()();

  /// When the puzzle was solved, or null.
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// Last save.
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {puzzleId};
}

/// The app's SQLite database.
///
/// Bump [schemaVersion] for every schema change, run
/// `dart run drift_dev make-migrations` and add the step in [migration];
/// the generated tests in `test/drift/` check every upgrade path.
@DriftDatabase(tables: [ProgressEntries])
class AppDatabase extends _$AppDatabase {
  /// Opens the database on the query executor [e].
  new(super.e);

  /// Opens the app's database file in the app documents folder.
  factory open() => AppDatabase(driftDatabase(name: 'cruzatema'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
