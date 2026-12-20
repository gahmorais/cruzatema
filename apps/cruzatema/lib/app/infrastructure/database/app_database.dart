import 'package:cruzatema/app/infrastructure/database/app_database.steps.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Saved progress: one row per started puzzle and one per daily challenge
/// attempt.
///
/// Grid state (letters, revealed and wrong squares) is stored as JSON text:
/// it is always read and written as a whole and never queried.
@DataClassName('ProgressRow')
class ProgressEntries extends Table {
  /// Puzzle id.
  TextColumn get puzzleId => text()();

  /// Local day (`YYYY-MM-DD`) of a daily challenge attempt; empty for the
  /// puzzle's own progress. Added in schema version 2.
  TextColumn get day => text().withDefault(const Constant(''))();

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
  Set<Column<Object>> get primaryKey => {puzzleId, day};
}

/// Store products the player owns, saved locally so they apply offline
/// and reconciled with the store on launch. Added in schema version 3.
@DataClassName('EntitlementRow')
class Entitlements extends Table {
  /// Store product id, for example `remove_ads`.
  TextColumn get productId => text()();

  /// Whether the store last confirmed the purchase.
  BoolColumn get owned => boolean()();

  /// Last change.
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {productId};
}

/// Free hints used per local day by players who removed ads. Added in
/// schema version 3.
@DataClassName('FreeHintRow')
class FreeHints extends Table {
  /// Local day (`YYYY-MM-DD`).
  TextColumn get day => text()();

  /// Hints used that day.
  IntColumn get used => integer()();

  @override
  Set<Column<Object>> get primaryKey => {day};
}

/// The app's SQLite database.
///
/// Bump [schemaVersion] for every schema change, run
/// `dart run drift_dev make-migrations` and add the step in [migration];
/// the generated tests in `test/drift/` check every upgrade path.
@DriftDatabase(tables: [ProgressEntries, Entitlements, FreeHints])
class AppDatabase extends _$AppDatabase {
  /// Opens the database on the query executor [e].
  new(super.e);

  /// Opens the app's database file in the app documents folder.
  factory open() => AppDatabase(driftDatabase(name: 'cruzatema'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      // v2: daily attempts get their own rows. The primary key changes, so
      // the table is rebuilt; existing rows keep an empty day.
      from1To2: (m, schema) => m.alterTable(
        TableMigration(
          schema.progressEntries,
          newColumns: [schema.progressEntries.day],
        ),
      ),
      // v3: purchases and the daily free-hint quota.
      from2To3: (m, schema) async {
        await m.createTable(schema.entitlements);
        await m.createTable(schema.freeHints);
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
