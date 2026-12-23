import 'package:crossword_domain/crossword_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ports.g.dart';

// Providers of the domain ports. They are declared unimplemented and
// overridden in `bootstrap/` (and with fakes in tests).

/// Bundled puzzle content.
@Riverpod(keepAlive: true)
PuzzleRepository puzzleRepository(Ref ref) => throw UnimplementedError();

/// Saved progress.
@Riverpod(keepAlive: true)
ProgressRepository progressRepository(Ref ref) => throw UnimplementedError();

/// How hints are granted.
@Riverpod(keepAlive: true)
HintPolicy hintPolicy(Ref ref) => throw UnimplementedError();

/// Current time.
@Riverpod(keepAlive: true)
Clock clock(Ref ref) => throw UnimplementedError();
