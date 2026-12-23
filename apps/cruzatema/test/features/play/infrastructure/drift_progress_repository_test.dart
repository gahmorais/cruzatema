import 'dart:io';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/infrastructure/database/app_database.dart';
import 'package:cruzatema/features/play/infrastructure/drift_progress_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakeClock clock;
  late DriftProgressRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = FakeClock(DateTime(2026, 12, 20, 9));
    repository = DriftProgressRepository(db, clock);
  });
  tearDown(() => db.close());

  final full = PuzzleProgress(
    puzzleId: 'frutas-001',
    filled: {const Position(0, 0): 'M', const Position(1, 2): 'U'},
    revealed: {const Position(1, 2)},
    wrong: {const Position(0, 0)},
    hintsUsed: 2,
    elapsed: const Duration(minutes: 3, milliseconds: 250),
  );

  const key = ProgressKey.puzzle('frutas-001');

  test('unknown puzzles have no progress', () async {
    expect(await repository.load(const ProgressKey.puzzle('nada')), isNull);
    expect(await repository.all(), isEmpty);
  });

  test('saves and loads every field', () async {
    await repository.save(key, full);
    expect(await repository.load(key), full);
  });

  test('saving again replaces the row and stamps the time', () async {
    await repository.save(key, full);
    clock.current = DateTime(2026, 12, 20, 10);
    final done = full.copyWith(completedAt: DateTime(2026, 12, 20, 10));
    await repository.save(key, done);
    expect(await repository.load(key), done);
    final rows = await db.select(db.progressEntries).get();
    expect(rows, hasLength(1));
    expect(rows.single.updatedAt, DateTime(2026, 12, 20, 10));
  });

  test('lists every saved puzzle by id', () async {
    await repository.save(
      const ProgressKey.puzzle('b'),
      PuzzleProgress(puzzleId: 'b'),
    );
    await repository.save(
      const ProgressKey.daily('a', '2026-12-20'),
      PuzzleProgress(puzzleId: 'a'),
    );
    await repository.save(
      const ProgressKey.puzzle('a'),
      PuzzleProgress(puzzleId: 'a'),
    );
    expect((await repository.all()).keys, [
      const ProgressKey.puzzle('a'),
      const ProgressKey.daily('a', '2026-12-20'),
      const ProgressKey.puzzle('b'),
    ]);
  });

  test('survives reopening the same database file', () async {
    final file = await _tempFile();
    final first = AppDatabase(NativeDatabase(file));
    await DriftProgressRepository(first, clock).save(key, full);
    await first.close();
    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    expect(await DriftProgressRepository(second, clock).load(key), full);
  });

  test('the same puzzle as theme and as daily is stored apart', () async {
    const daily = ProgressKey.daily('frutas-001', '2026-12-20');
    await repository.save(key, full);
    await repository.save(daily, PuzzleProgress(puzzleId: 'frutas-001'));
    expect(await repository.load(key), full);
    expect(
      await repository.load(daily),
      PuzzleProgress(puzzleId: 'frutas-001'),
    );
    expect(
      await repository.load(
        const ProgressKey.daily('frutas-001', '2026-12-21'),
      ),
      isNull,
    );
  });

  test('refuses progress saved under another puzzle', () {
    expect(
      () => repository.save(const ProgressKey.puzzle('outro'), full),
      throwsArgumentError,
    );
  });
}

Future<File> _tempFile() async {
  final dir = await Directory.systemTemp.createTemp('cruzatema-db');
  addTearDown(() => dir.delete(recursive: true));
  return File('${dir.path}/test.sqlite');
}
