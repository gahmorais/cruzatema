/// Pure Dart domain for CruzaTema: entities, value objects, use cases and
/// ports. Must not depend on Flutter or on any other package of the repo.
library;

export 'src/events/domain_event.dart';
export 'src/model/cell.dart';
export 'src/model/direction.dart';
export 'src/model/entry.dart';
export 'src/model/grid.dart';
export 'src/model/normalized_answer.dart';
export 'src/model/position.dart';
export 'src/model/progress_key.dart';
export 'src/model/puzzle.dart';
export 'src/model/puzzle_progress.dart';
export 'src/model/puzzle_summary.dart';
export 'src/model/puzzle_theme.dart';
export 'src/ports/clock.dart';
export 'src/ports/hint_policy.dart';
export 'src/ports/progress_repository.dart';
export 'src/ports/puzzle_repository.dart';
export 'src/ports/random_source.dart';
export 'src/usecases/check_entry.dart';
export 'src/usecases/check_puzzle.dart';
export 'src/usecases/clear_cell.dart';
export 'src/usecases/compute_daily_streak.dart';
export 'src/usecases/compute_progress.dart';
export 'src/usecases/fill_cell.dart';
export 'src/usecases/get_daily_puzzle.dart';
export 'src/usecases/navigation.dart';
export 'src/usecases/progress_update.dart'
    show ProgressUpdate, isFilled, isSolved;
export 'src/usecases/reveal_entry.dart';
export 'src/usecases/reveal_letter.dart';
export 'src/util/fnv.dart';
