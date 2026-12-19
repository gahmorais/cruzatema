import 'package:crossword_domain/crossword_domain.dart';

const l = LetterCell();
const b = BlockCell();

Entry entry(
  String id,
  Direction direction,
  int row,
  int col,
  String answer, [
  String? clue,
]) => Entry(
  id: id,
  direction: direction,
  start: Position(row, col),
  answer: NormalizedAnswer(answer),
  clue: clue ?? 'Dica de $answer',
);

/// ```text
/// M A R      1 . 2
/// E # U      . # .
/// U V A      3 . .
/// ```
List<Entry> americanasEntries() => [
  entry('a1', Direction.across, 0, 0, 'MAR', 'Grande extensão de água'),
  entry('a3', Direction.across, 2, 0, 'UVA', 'Fruta do vinho'),
  entry('d1', Direction.down, 0, 0, 'MEU', 'Pronome possessivo'),
  entry('d2', Direction.down, 0, 2, 'RUA', 'Via pública'),
];

Grid americanasGrid() =>
    Grid(width: 3, height: 3, cells: const [l, l, l, l, b, l, l, l, l]);

Puzzle americanas({String id = 'tst-001'}) => Puzzle(
  id: id,
  themeId: 'tst',
  format: PuzzleFormat.americanas,
  difficulty: 1,
  grid: americanasGrid(),
  entries: americanasEntries(),
);

/// ```text
/// [→a1 ↓d1] O  I
///   P       #  #
///   E       #  #
/// ```
Puzzle diretas() => Puzzle(
  id: 'dir-001',
  themeId: 'tst',
  format: PuzzleFormat.diretas,
  difficulty: 2,
  grid: Grid(
    width: 3,
    height: 3,
    cells: [
      ClueCell(const [
        ClueRef('a1', ClueArrow.right),
        ClueRef('d1', ClueArrow.down),
      ]),
      l, l, //
      l, b, b, //
      l, b, b,
    ],
  ),
  entries: [
    entry('a1', Direction.across, 0, 1, 'OI', 'Saudação'),
    entry('d1', Direction.down, 1, 0, 'Pé', 'Parte do corpo'),
  ],
);

/// ```text
/// [↳a1 ↴d1] N  #
///   S       O  L
/// ```
Puzzle diretasBentArrows() => Puzzle(
  id: 'dir-002',
  themeId: 'tst',
  format: PuzzleFormat.diretas,
  difficulty: 3,
  grid: Grid(
    width: 3,
    height: 2,
    cells: [
      ClueCell(const [
        ClueRef('a1', ClueArrow.downThenRight),
        ClueRef('d1', ClueArrow.rightThenDown),
      ]),
      l, b, //
      l, l, l,
    ],
  ),
  entries: [
    entry('a1', Direction.across, 1, 0, 'SOL'),
    entry('d1', Direction.down, 0, 1, 'NO'),
  ],
);

/// Fills every letter of [puzzle] except [except].
PuzzleProgress filledExcept(Puzzle puzzle, Set<Position> except) =>
    PuzzleProgress(
      puzzleId: puzzle.id,
      filled: {
        for (final p in puzzle.letterPositions)
          if (!except.contains(p)) p: puzzle.solutionAt(p),
      },
    );
