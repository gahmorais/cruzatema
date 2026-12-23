import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/domain_events.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/features/play/application/play_controller.dart';
import 'package:cruzatema/features/play/application/play_session.dart';
import 'package:cruzatema/features/play/application/play_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import '../../../support/in_memory_progress_repository.dart';

const americanasId = 'teste-americanas-001';
const diretasId = 'teste-diretas-001';

void main() {
  late ProviderContainer container;
  late InMemoryProgressRepository progress;
  late FakeClock clock;
  late FakeHintPolicy hints;
  late List<DomainEvent> events;

  setUp(() {
    progress = InMemoryProgressRepository();
    clock = FakeClock(DateTime(2026, 12, 19, 10));
    hints = FakeHintPolicy();
    container = ProviderContainer(
      overrides: [
        puzzleRepositoryProvider.overrideWithValue(
          FakePuzzleRepository([
            fixture('americanas-3x3'),
            fixture('diretas-straight-arrows'),
          ]),
        ),
        progressRepositoryProvider.overrideWithValue(progress),
        hintPolicyProvider.overrideWithValue(hints),
        clockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(container.dispose);
    events = [];
    container.read(domainEventBusProvider).events.listen(events.add);
  });

  Future<PlayState> open(String id) async {
    container.listen(playControllerProvider(PlaySession.theme(id)), (_, _) {});
    return await container.read(
      playControllerProvider(PlaySession.theme(id)).future,
    );
  }

  PlayState stateOf(String id) => container
      .read(playControllerProvider(PlaySession.theme(id)))
      .requireValue;

  PlayController controllerOf(String id) =>
      container.read(playControllerProvider(PlaySession.theme(id)).notifier);

  test('starts at the first entry and announces the puzzle', () async {
    final s = await open(americanasId);
    expect(s.selected, const Position(0, 0));
    expect(s.direction, Direction.across);
    expect(s.activeEntry.answer.value, 'MAR');
    await pumpEventQueue();
    expect(events, [const PuzzleStarted(americanasId)]);
  });

  test('resumes saved progress at the first unfinished entry', () async {
    await progress.save(
      const ProgressKey.puzzle(americanasId),
      PuzzleProgress(
        puzzleId: americanasId,
        filled: {
          const Position(0, 0): 'M',
          const Position(0, 1): 'A',
          const Position(0, 2): 'R',
        },
        elapsed: const Duration(minutes: 2),
      ),
    );
    final s = await open(americanasId);
    expect(s.activeEntry.answer.value, 'UVA');
    expect(s.selected, const Position(2, 0));
  });

  test('tapping selects; tapping again switches direction', () async {
    await open(americanasId);
    final c = controllerOf(americanasId)..tapCell(const Position(0, 2));
    expect(stateOf(americanasId).selected, const Position(0, 2));
    expect(stateOf(americanasId).direction, Direction.across);
    c.tapCell(const Position(0, 2));
    expect(stateOf(americanasId).direction, Direction.down);
    c.tapCell(const Position(1, 1));
    expect(stateOf(americanasId).selected, const Position(0, 2));
    c.tapCell(const Position(1, 0));
    expect(stateOf(americanasId).direction, Direction.down);
  });

  test('typing fills, advances and saves', () async {
    await open(americanasId);
    controllerOf(americanasId)
      ..typeLetter('m')
      ..typeLetter('a');
    final s = stateOf(americanasId);
    expect(s.progress.letterAt(const Position(0, 0)), 'M');
    expect(s.progress.letterAt(const Position(0, 1)), 'A');
    expect(s.selected, const Position(0, 2));
    await pumpEventQueue();
    expect(
      (await progress.load(const ProgressKey.puzzle(americanasId)))
          ?.filled
          .length,
      2,
    );
  });

  test('finishing an entry jumps to the next unfinished one', () async {
    await open(americanasId);
    controllerOf(americanasId)
      ..typeLetter('M')
      ..typeLetter('A')
      ..typeLetter('R');
    final s = stateOf(americanasId);
    expect(s.activeEntry.answer.value, 'UVA');
    expect(s.selected, const Position(2, 0));
  });

  test('typing over a filled entry goes back to its empty squares', () async {
    await open(americanasId);
    controllerOf(americanasId)
      ..tapCell(const Position(0, 2))
      ..typeLetter('R');
    expect(stateOf(americanasId).selected, const Position(0, 0));
  });

  test('backspace erases here, or steps back and erases', () async {
    await open(americanasId);
    final c = controllerOf(americanasId)
      ..typeLetter('M')
      ..typeLetter('A')
      ..backspace();
    expect(stateOf(americanasId).selected, const Position(0, 1));
    expect(stateOf(americanasId).progress.filled.length, 1);
    c
      ..tapCell(const Position(0, 0))
      ..backspace();
    expect(stateOf(americanasId).progress.filled, isEmpty);
    c.backspace();
    expect(stateOf(americanasId).progress.filled, isEmpty);
  });

  test('completing counts time, saves and announces', () async {
    await open(americanasId);
    clock.current = clock.current.add(const Duration(minutes: 3));
    final c = controllerOf(americanasId);
    'MARUVAEU'.split('').forEach(c.typeLetter);
    final s = stateOf(americanasId);
    expect(s.isCompleted, isTrue);
    expect(s.progress.elapsed, const Duration(minutes: 3));
    await pumpEventQueue();
    expect(events.last, isA<PuzzleCompleted>());
    expect(
      (await progress.load(const ProgressKey.puzzle(americanasId)))
          ?.isCompleted,
      isTrue,
    );
    c.typeLetter('X');
    expect(stateOf(americanasId).progress, s.progress);
  });

  test('a full grid with errors marks them and goes to the first', () async {
    await open(americanasId);
    final c = controllerOf(americanasId);
    'MARUVAEX'.split('').forEach(c.typeLetter);
    var s = stateOf(americanasId);
    expect(s.isCompleted, isFalse);
    expect(s.isFilledWithErrors, isTrue);
    expect(s.progress.wrong, hasLength(1));
    expect(s.selected, s.progress.wrong.single);
    // Fixing the letter solves the puzzle.
    c.typeLetter(s.puzzle.solutionAt(s.selected));
    s = stateOf(americanasId);
    expect(s.isCompleted, isTrue);
    expect(s.isFilledWithErrors, isFalse);
  });

  test('a saved full grid with errors opens with them marked', () async {
    await progress.save(
      const ProgressKey.puzzle(americanasId),
      PuzzleProgress(
        puzzleId: americanasId,
        filled: {
          const Position(0, 0): 'M',
          const Position(0, 1): 'A',
          const Position(0, 2): 'R',
          const Position(1, 0): 'E',
          const Position(1, 2): 'U',
          const Position(2, 0): 'U',
          const Position(2, 1): 'X',
          const Position(2, 2): 'A',
        },
      ),
    );
    final s = await open(americanasId);
    expect(s.isFilledWithErrors, isTrue);
    expect(s.progress.wrong, {const Position(2, 1)});
    expect(s.selected, const Position(2, 1));
    expect(s.activeEntry.answer.value, 'UVA');
  });

  test('check marks wrong letters of the active entry', () async {
    await open(americanasId);
    controllerOf(americanasId)
      ..typeLetter('X')
      ..checkEntry();
    expect(stateOf(americanasId).progress.wrong, {const Position(0, 0)});
  });

  test('granted hints reveal; denied hints change nothing', () async {
    await open(americanasId);
    final c = controllerOf(americanasId);
    expect(await c.revealLetter(), isA<HintGranted>());
    expect(stateOf(americanasId).progress.revealed, {const Position(0, 0)});
    expect(stateOf(americanasId).selected, const Position(0, 1));
    expect(await c.revealEntry(), isA<HintGranted>());
    expect(stateOf(americanasId).progress.hintsUsed, 2);
    expect(hints.requests.map((r) => r.kind), [
      HintKind.letter,
      HintKind.entry,
    ]);

    hints.decision = const HintDenied(HintDenialReason.adUnavailable);
    final before = stateOf(americanasId).progress;
    expect(await c.revealLetter(), hints.decision);
    expect(stateOf(americanasId).progress, before);
  });

  test('moves between entries and toggles direction', () async {
    await open(americanasId);
    final c = controllerOf(americanasId)..moveToEntry();
    expect(stateOf(americanasId).activeEntry.answer.value, 'UVA');
    c.moveToEntry(backwards: true);
    expect(stateOf(americanasId).activeEntry.answer.value, 'MAR');
    c.toggleDirection();
    expect(stateOf(americanasId).activeEntry.answer.value, 'MEU');
    c
      ..tapCell(const Position(0, 1))
      ..toggleDirection();
    expect(stateOf(americanasId).direction, Direction.across);
  });

  test('tapping a clue square selects its entries in turn', () async {
    await open(diretasId);
    final c = controllerOf(diretasId)..tapCell(const Position(0, 0));
    final first = stateOf(diretasId).activeEntry.id;
    c.tapCell(const Position(0, 0));
    expect(stateOf(diretasId).activeEntry.id, isNot(first));
    c.tapCell(const Position(0, 0));
    expect(stateOf(diretasId).activeEntry.id, first);
  });

  test('cell views reflect the state', () async {
    final s = await open(americanasId);
    final selected = s.cellView(const Position(0, 0));
    expect(selected.kind, CellKind.letter);
    expect(selected.selected, isTrue);
    expect(selected.number, 1);
    expect(s.cellView(const Position(0, 1)).inActiveEntry, isTrue);
    expect(s.cellView(const Position(1, 0)).inActiveEntry, isFalse);
    expect(s.cellView(const Position(1, 1)).kind, CellKind.block);
    final diretas = await open(diretasId);
    final clue = diretas.cellView(const Position(0, 0));
    expect(clue.kind, CellKind.clue);
    expect(clue.arrows, [ClueArrow.right, ClueArrow.down]);
    expect(clue.holdsActiveClue, isTrue);
    expect(diretas.cellView(const Position(0, 1)).number, isNull);
    expect(
      const CellView(kind: CellKind.block),
      equals(const CellView(kind: CellKind.block)),
    );
    expect(
      const CellView(kind: CellKind.block).hashCode,
      const CellView(kind: CellKind.block).hashCode,
    );
  });

  group('play time and saving', () {
    test('the clock stops while paused', () async {
      await open(americanasId);
      final c = controllerOf(americanasId)..typeLetter('M');
      clock.current = clock.current.add(const Duration(minutes: 1));
      c.pause();
      expect(
        stateOf(americanasId).progress.elapsed,
        const Duration(minutes: 1),
      );
      await pumpEventQueue();
      expect(
        (await progress.load(const ProgressKey.puzzle(americanasId)))?.elapsed,
        const Duration(minutes: 1),
      );
      clock.current = clock.current.add(const Duration(hours: 1));
      c
        ..pause()
        ..resume();
      clock.current = clock.current.add(const Duration(seconds: 30));
      c.typeLetter('A');
      expect(
        stateOf(americanasId).progress.elapsed,
        const Duration(minutes: 1, seconds: 30),
      );
      c.resume();
    });

    test('closing the screen saves the time of a started puzzle', () async {
      final sub = container.listen(
        playControllerProvider(const PlaySession.theme(americanasId)),
        (_, _) {},
      );
      await container.read(
        playControllerProvider(const PlaySession.theme(americanasId)).future,
      );
      controllerOf(americanasId).typeLetter('M');
      clock.current = clock.current.add(const Duration(minutes: 2));
      sub.close();
      await pumpEventQueue();
      expect(
        (await progress.load(const ProgressKey.puzzle(americanasId)))?.elapsed,
        const Duration(minutes: 2),
      );
    });

    test('opening without playing does not create progress', () async {
      final sub = container.listen(
        playControllerProvider(const PlaySession.theme(americanasId)),
        (_, _) {},
      );
      await container.read(
        playControllerProvider(const PlaySession.theme(americanasId)).future,
      );
      clock.current = clock.current.add(const Duration(minutes: 2));
      controllerOf(americanasId)
        ..pause()
        ..resume();
      sub.close();
      await pumpEventQueue();
      expect(
        await progress.load(const ProgressKey.puzzle(americanasId)),
        isNull,
      );
    });

    test('moving the cursor alone saves nothing', () async {
      await open(americanasId);
      controllerOf(americanasId)
        ..tapCell(const Position(0, 2))
        ..moveToEntry();
      await pumpEventQueue();
      expect(
        await progress.load(const ProgressKey.puzzle(americanasId)),
        isNull,
      );
    });
  });

  test('a daily attempt keeps its own progress', () async {
    await progress.save(
      const ProgressKey.puzzle(americanasId),
      filledCompletely(),
    );
    const daily = PlaySession.daily(americanasId, '2026-12-19');
    container.listen(playControllerProvider(daily), (_, _) {});
    final s = await container.read(playControllerProvider(daily).future);
    expect(s.isCompleted, isFalse);
    expect(s.progress.filled, isEmpty);
    container.read(playControllerProvider(daily).notifier).typeLetter('M');
    await pumpEventQueue();
    expect((await progress.load(daily.progressKey))?.filled.length, 1);
    expect(
      (await progress.load(const ProgressKey.puzzle(americanasId)))
          ?.isCompleted,
      isTrue,
    );
  });
}

PuzzleProgress filledCompletely() => PuzzleProgress(
  puzzleId: americanasId,
  filled: {
    for (final (i, letter) in 'MAREUUVA'.split('').indexed)
      [
        const Position(0, 0),
        const Position(0, 1),
        const Position(0, 2),
        const Position(1, 0),
        const Position(1, 2),
        const Position(2, 0),
        const Position(2, 1),
        const Position(2, 2),
      ][i]: letter,
  },
  completedAt: DateTime(2026, 12),
);
