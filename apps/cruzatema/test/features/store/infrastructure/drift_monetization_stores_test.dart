import 'package:cruzatema/app/infrastructure/database/app_database.dart';
import 'package:cruzatema/features/store/infrastructure/drift_monetization_stores.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('entitlements are saved, updated and kept per product', () async {
    final clock = FakeClock(DateTime(2026, 12, 20, 9));
    final store = DriftEntitlementStore(db, clock);
    expect(await store.isOwned('remove_ads'), isFalse);

    await store.setOwned('remove_ads', owned: true);
    expect(await store.isOwned('remove_ads'), isTrue);
    expect(await store.isOwned('other'), isFalse);

    clock.current = DateTime(2026, 12, 21);
    await store.setOwned('remove_ads', owned: false);
    expect(await store.isOwned('remove_ads'), isFalse);
    final rows = await db.select(db.entitlements).get();
    expect(rows.single.updatedAt, DateTime(2026, 12, 21));
  });

  test('free hints are counted per day', () async {
    final store = DriftFreeHintStore(db);
    expect(await store.usedOn('2026-12-20'), 0);
    await store.use('2026-12-20');
    await store.use('2026-12-20');
    await store.use('2026-12-21');
    expect(await store.usedOn('2026-12-20'), 2);
    expect(await store.usedOn('2026-12-21'), 1);
  });
}
