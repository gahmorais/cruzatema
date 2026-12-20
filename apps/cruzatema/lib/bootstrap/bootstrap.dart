import 'package:cruzatema/app/app.dart';
import 'package:cruzatema/app/database.dart';
import 'package:cruzatema/app/infrastructure/database/app_database.dart';
import 'package:cruzatema/app/infrastructure/system_clock.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/features/play/infrastructure/asset_puzzle_repository.dart';
import 'package:cruzatema/features/play/infrastructure/drift_progress_repository.dart';
import 'package:cruzatema/features/play/infrastructure/unlimited_hint_policy.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';

/// Composition root: binds each domain port to its adapter.
List<Override> productionOverrides(AppDatabase database) {
  const clock = SystemClock();
  return [
    appDatabaseProvider.overrideWithValue(database),
    puzzleRepositoryProvider.overrideWithValue(
      AssetPuzzleRepository(rootBundle),
    ),
    progressRepositoryProvider.overrideWithValue(
      DriftProgressRepository(database, clock),
    ),
    hintPolicyProvider.overrideWithValue(const UnlimitedHintPolicy()),
    clockProvider.overrideWithValue(clock),
  ];
}

/// Starts the app with the production adapters.
void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: productionOverrides(AppDatabase.open()),
      child: const CruzaTemaApp(),
    ),
  );
}
