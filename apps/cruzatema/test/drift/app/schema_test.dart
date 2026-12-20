import 'package:cruzatema/app/infrastructure/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

/// Checks the database the app creates against the schema snapshots in
/// `drift_schemas/` (refresh them with `dart run drift_dev make-migrations`
/// after bumping `schemaVersion`; that also generates upgrade tests).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('a new database matches the latest snapshot', () async {
    final latest = GeneratedHelper.versions.last;
    final connection = await verifier.startAt(latest);
    final db = AppDatabase(connection);
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, latest);
  });

  test('schemaVersion has a snapshot', () {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(GeneratedHelper.versions, contains(db.schemaVersion));
  });
}
