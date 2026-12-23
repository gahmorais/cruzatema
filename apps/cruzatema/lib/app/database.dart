import 'package:cruzatema/app/infrastructure/database/app_database.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'database.g.dart';

/// The app's database, opened once in `bootstrap/`.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) => throw UnimplementedError();
