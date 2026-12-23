import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/infrastructure/database/app_database.dart';
import 'package:cruzatema/features/store/application/monetization_stores.dart';

/// [EntitlementStore] in the app's database.
final class DriftEntitlementStore implements EntitlementStore {
  /// Creates the store over [_db]; [_clock] stamps changes.
  new(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  @override
  Future<bool> isOwned(String productId) async {
    final row = await (_db.select(
      _db.entitlements,
    )..where((t) => t.productId.equals(productId))).getSingleOrNull();
    return row?.owned ?? false;
  }

  @override
  Future<void> setOwned(String productId, {required bool owned}) => _db
      .into(_db.entitlements)
      .insertOnConflictUpdate(
        EntitlementsCompanion.insert(
          productId: productId,
          owned: owned,
          updatedAt: _clock.now(),
        ),
      );
}

/// [FreeHintStore] in the app's database.
final class DriftFreeHintStore implements FreeHintStore {
  /// Creates the store over [_db].
  new(this._db);

  final AppDatabase _db;

  @override
  Future<int> usedOn(String day) async {
    final row = await (_db.select(
      _db.freeHints,
    )..where((t) => t.day.equals(day))).getSingleOrNull();
    return row?.used ?? 0;
  }

  @override
  Future<void> use(String day) => _db.customStatement(
    'INSERT INTO free_hints (day, used) VALUES (?, 1) '
    'ON CONFLICT(day) DO UPDATE SET used = used + 1',
    [day],
  );
}
