import 'dart:async';

import 'package:crossword_domain/crossword_domain.dart';
import 'package:cruzatema/app/domain_events.dart';
import 'package:cruzatema/app/ports.dart';
import 'package:cruzatema/features/play/application/play_session.dart';
import 'package:cruzatema/features/play/application/play_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'play_controller.g.dart';

/// Drives one puzzle: turns taps and key presses into domain use cases,
/// saves progress and publishes domain events.
@riverpod
class PlayController extends _$PlayController {
  /// Play time counted before the current run of the clock.
  Duration _elapsedBefore = Duration.zero;
  late DateTime _sessionStart;
  bool _paused = false;

  /// Last progress, saved when the screen closes.
  PuzzleProgress? _latest;

  /// Whether there is anything worth saving: a stored row or a change.
  /// Opening a puzzle without playing does not mark it as started.
  bool _worthSaving = false;

  Clock get _clock => ref.read(clockProvider);

  @override
  Future<PlayState> build(PlaySession session) async {
    final puzzleId = session.puzzleId;
    final key = session.progressKey;
    final repository = ref.watch(progressRepositoryProvider);
    final clock = ref.watch(clockProvider);
    final puzzle = await ref.watch(puzzleRepositoryProvider).byId(puzzleId);
    final saved = await repository.load(key);
    var progress = saved ?? PuzzleProgress(puzzleId: puzzleId);
    // Wrong marks are not saved: a grid left full of letters but unsolved
    // gets them back on opening, so the player sees what to fix.
    if (!progress.isCompleted && isFilled(puzzle, progress)) {
      progress = const CheckPuzzle()(puzzle, progress).progress;
    }
    _elapsedBefore = progress.elapsed;
    _sessionStart = clock.now();
    _latest = progress;
    _worthSaving = saved != null;
    ref.onDispose(() {
      final latest = _latest;
      if (latest != null && _worthSaving && !latest.isCompleted) {
        unawaited(
          repository.save(key, latest.copyWith(elapsed: _elapsed(clock))),
        );
      }
    });
    if (!progress.isCompleted) {
      ref.read(domainEventBusProvider).publish(PuzzleStarted(puzzleId));
    }
    final initial = PlayState.initial(puzzle, progress);
    return _atFirstWrong(initial) ?? initial;
  }

  /// [s] with the selection on its first wrong letter, if the grid is full
  /// with errors; otherwise null.
  PlayState? _atFirstWrong(PlayState s) {
    if (!s.isFilledWithErrors) return null;
    final first = s.puzzle.letterPositions
        .where(s.progress.wrong.contains)
        .firstOrNull;
    if (first == null) return null;
    final direction = s.puzzle.entryAt(first, s.direction) != null
        ? s.direction
        : s.direction.other;
    return s.copyWith(selected: first, direction: direction);
  }

  Duration _elapsed(Clock clock) => _paused
      ? _elapsedBefore
      : _elapsedBefore + clock.now().difference(_sessionStart);

  /// Stops the clock and saves, for example when the app goes to the
  /// background.
  void pause() {
    final s = _current;
    if (s == null || _paused) return;
    _elapsedBefore = _elapsed(_clock);
    _paused = true;
    final progress = s.progress.copyWith(elapsed: _elapsedBefore);
    _latest = progress;
    state = AsyncData(s.copyWith(progress: progress));
    if (_worthSaving) {
      unawaited(
        ref
            .read(progressRepositoryProvider)
            .save(session.progressKey, progress),
      );
    }
  }

  /// Restarts the clock after [pause].
  void resume() {
    if (!_paused) return;
    _sessionStart = _clock.now();
    _paused = false;
  }

  PlayState? get _current {
    final s = state.value;
    return s == null || s.isCompleted ? null : s;
  }

  /// Progress with the play time counted up to now.
  PuzzleProgress _timed(PlayState s) =>
      s.progress.copyWith(elapsed: _elapsed(_clock));

  void _apply(PlayState s, ProgressUpdate update, {Position? select}) {
    final next = s.copyWith(
      progress: update.progress,
      selected: select ?? s.selected,
    );
    // A letter written in a full grid that is still wrong somewhere: go to
    // the first wrong letter instead of the next entry.
    final letterChanged = !identical(update.progress.filled, s.progress.filled);
    state = AsyncData(letterChanged ? _atFirstWrong(next) ?? next : next);
    if (update.progress == s.progress) return;
    _latest = update.progress;
    _worthSaving = true;
    unawaited(
      ref
          .read(progressRepositoryProvider)
          .save(session.progressKey, update.progress),
    );
    final bus = ref.read(domainEventBusProvider);
    update.events.forEach(bus.publish);
  }

  /// Selects a square. Tapping the selected letter square switches
  /// direction; tapping a clue square selects its entry (the other one, if
  /// it holds two and one is active).
  void tapCell(Position position) {
    final s = _current;
    if (s == null) return;
    switch (s.puzzle.grid.cellAt(position)) {
      case BlockCell():
        return;
      case ClueCell(:final clues):
        final active = clues.indexWhere((c) => c.entryId == s.activeEntry.id);
        final ref = clues[active >= 0 ? (active + 1) % clues.length : 0];
        selectEntry(s.puzzle.entryById(ref.entryId));
      case LetterCell():
        state = AsyncData(
          s.copyWith(
            selected: position,
            direction: directionAfterTap(
              s.puzzle,
              position,
              current: s.selected,
              direction: s.direction,
            ),
          ),
        );
    }
  }

  /// Makes [entry] active, at its first empty square.
  void selectEntry(Entry entry) {
    final s = _current;
    if (s == null) return;
    state = AsyncData(
      s.copyWith(
        selected: firstEmptyPosition(entry, s.progress),
        direction: entry.direction,
      ),
    );
  }

  /// Moves to the next (or previous) entry with empty squares.
  void moveToEntry({bool backwards = false}) {
    final s = _current;
    if (s == null) return;
    selectEntry(
      nextEntry(s.puzzle, s.activeEntry, s.progress, backwards: backwards),
    );
  }

  /// Switches direction if an entry runs the other way at the selection.
  void toggleDirection() {
    final s = _current;
    if (s == null) return;
    if (s.puzzle.entryAt(s.selected, s.direction.other) != null) {
      state = AsyncData(s.copyWith(direction: s.direction.other));
    }
  }

  /// Writes [letter] in the selected square and advances.
  void typeLetter(String letter) {
    final s = _current;
    if (s == null) return;
    final update = FillCell(_clock)(s.puzzle, _timed(s), s.selected, letter);
    _apply(s, update, select: _advance(s, update.progress));
  }

  /// Square after typing: the next empty one in the entry, else the first
  /// empty one before it, else the next unfinished entry.
  Position _advance(PlayState s, PuzzleProgress progress) {
    final entry = s.activeEntry;
    final next = nextEmptyPosition(entry, s.selected, progress);
    if (next != null) return next;
    if (!entry.positions.every(progress.filled.containsKey)) {
      return firstEmptyPosition(entry, progress);
    }
    final following = nextEntry(s.puzzle, entry, progress);
    if (following.direction != s.direction) {
      // The direction changes with the entry; set it before selecting.
      state = AsyncData(s.copyWith(direction: following.direction));
    }
    return firstEmptyPosition(following, progress);
  }

  /// Erases the selected square, or the previous one if it is empty.
  void backspace() {
    final s = _current;
    if (s == null) return;
    const clear = ClearCell();
    if (s.progress.filled.containsKey(s.selected) &&
        !s.progress.revealed.contains(s.selected)) {
      _apply(s, clear(s.puzzle, _timed(s), s.selected));
      return;
    }
    final previous = previousPosition(s.activeEntry, s.selected);
    if (previous == null) return;
    _apply(s, clear(s.puzzle, _timed(s), previous), select: previous);
  }

  /// Marks the wrong letters of the active entry.
  void checkEntry() {
    final s = _current;
    if (s == null) return;
    _apply(s, const CheckEntry()(s.puzzle, _timed(s), s.activeEntry.id));
  }

  /// Asks the hint policy for a hint and, if granted, reveals the selected
  /// letter. Returns the policy's decision.
  Future<HintDecision> revealLetter() => _hint(HintKind.letter);

  /// Like [revealLetter], for the whole active entry.
  Future<HintDecision> revealEntry() => _hint(HintKind.entry);

  static const _notPlaying = HintDenied(HintDenialReason.adUnavailable);

  Future<HintDecision> _hint(HintKind kind) async {
    final before = _current;
    if (before == null) return _notPlaying;
    final request = HintRequested(before.puzzle.id, kind);
    ref.read(domainEventBusProvider).publish(request);
    final decision = await ref.read(hintPolicyProvider).requestHint(request);
    final s = _current;
    if (decision is! HintGranted || s == null || !ref.mounted) return decision;
    final update = switch (kind) {
      HintKind.letter => RevealLetter(_clock)(s.puzzle, _timed(s), s.selected),
      HintKind.entry => RevealEntry(_clock)(
        s.puzzle,
        _timed(s),
        s.activeEntry.id,
      ),
    };
    _apply(s, update, select: _advance(s, update.progress));
    return decision;
  }
}
