import 'dart:convert';
import 'dart:io';

import 'package:cruzatema/features/play/infrastructure/asset_puzzle_repository.dart';
import 'package:cruzatema/features/play/infrastructure/json_reader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final class MapBundle extends CachingAssetBundle {
  new(this.files);

  final Map<String, String> files;
  final loads = <String>[];

  @override
  Future<ByteData> load(String key) async {
    loads.add(key);
    final content = files[key];
    if (content == null) throw StateError('missing $key');
    return ByteData.sublistView(utf8.encode(content));
  }
}

String readFixture(String path) =>
    File('../../schema/fixtures/$path').readAsStringSync();

void main() {
  Map<String, String> files() => {
    'assets/puzzles/index.json': readFixture('index/valid/index.json'),
    'assets/puzzles/teste/teste-americanas-001.json': readFixture(
      'valid/americanas-3x3.json',
    ),
  };

  test('reads themes, puzzles and the daily pool from the index', () async {
    final repository = AssetPuzzleRepository(MapBundle(files()));
    expect((await repository.themes()).map((t) => t.id), ['teste', 'vazio']);
    expect(await repository.puzzlesOf('teste'), hasLength(3));
    expect(await repository.puzzlesOf('nao-existe'), isEmpty);
    expect(await repository.dailyPool(), hasLength(2));
  });

  test('loads each file once', () async {
    final bundle = MapBundle(files());
    final repository = AssetPuzzleRepository(bundle);
    final a = await repository.byId('teste-americanas-001');
    final b = await repository.byId('teste-americanas-001');
    await repository.themes();
    expect(identical(a, b), isTrue);
    expect(bundle.loads, [
      'assets/puzzles/index.json',
      'assets/puzzles/teste/teste-americanas-001.json',
    ]);
  });

  test('unknown ids and broken files fail, and can be retried', () async {
    final bundle = MapBundle(files());
    final repository = AssetPuzzleRepository(bundle);
    expect(repository.byId('nao-existe'), throwsArgumentError);
    // Listed in the index but missing from the bundle.
    await expectLater(repository.byId('teste-diretas-001'), throwsA(anything));
    bundle.files['assets/puzzles/teste/teste-diretas-001.json'] = readFixture(
      'valid/diretas-straight-arrows.json',
    );
    expect(
      (await repository.byId('teste-diretas-001')).id,
      'teste-diretas-001',
    );
  });

  test('a broken index fails and is read again on the next call', () async {
    final bundle = MapBundle({
      'assets/puzzles/index.json': '{"schemaVersion": 9}',
    });
    final repository = AssetPuzzleRepository(bundle);
    await expectLater(
      repository.themes(),
      throwsA(isA<UnsupportedSchemaVersionException>()),
    );
    bundle.files['assets/puzzles/index.json'] = readFixture(
      'index/valid/index.json',
    );
    expect(await repository.themes(), hasLength(2));
  });
}
