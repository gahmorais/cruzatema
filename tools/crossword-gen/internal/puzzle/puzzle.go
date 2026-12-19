// Package puzzle holds the JSON contract shared with the app
// (schema/puzzle.v1.schema.json and schema/index.v1.schema.json) and its
// validation.
package puzzle

// SchemaVersion is the contract version this package reads and writes.
const SchemaVersion = 1

// Format is the layout style of a puzzle.
type Format string

// Puzzle formats.
const (
	Diretas    Format = "diretas"
	Americanas Format = "americanas"
)

// Direction is the reading direction of an entry.
type Direction string

// Entry directions.
const (
	Across Direction = "across"
	Down   Direction = "down"
)

// Delta returns the row and column offset of one step in d.
func (d Direction) Delta() (dr, dc int) {
	if d == Across {
		return 0, 1
	}
	return 1, 0
}

// Arrow tells where the answer of a clue starts and which way it runs.
type Arrow string

// Clue arrows.
const (
	ArrowRight         Arrow = "right"
	ArrowDown          Arrow = "down"
	ArrowDownThenRight Arrow = "downThenRight"
	ArrowRightThenDown Arrow = "rightThenDown"
)

// Start returns the first square of the answer of a clue at (row, col) and
// the answer's direction.
func (a Arrow) Start(row, col int) (r, c int, d Direction) {
	switch a {
	case ArrowRight:
		return row, col + 1, Across
	case ArrowDown:
		return row + 1, col, Down
	case ArrowDownThenRight:
		return row + 1, col, Across
	default:
		return row, col + 1, Down
	}
}

// Cell types.
const (
	CellLetter = "L"
	CellBlock  = "B"
	CellClue   = "C"
)

// Cell is one square of the grid.
type Cell struct {
	T     string    `json:"t"`
	Clues []ClueRef `json:"clues,omitempty"`
}

// ClueRef is a clue printed in a clue cell.
type ClueRef struct {
	Entry string `json:"entry"`
	Arrow Arrow  `json:"arrow"`
}

// Entry is one word of the puzzle.
type Entry struct {
	ID        string    `json:"id"`
	Direction Direction `json:"direction"`
	Row       int       `json:"row"`
	Col       int       `json:"col"`
	Answer    string    `json:"answer"`
	Clue      string    `json:"clue"`
}

// Puzzle is a puzzle file, field order matching the schema.
type Puzzle struct {
	SchemaVersion int     `json:"schemaVersion"`
	ID            string  `json:"id"`
	Theme         string  `json:"theme"`
	Format        Format  `json:"format"`
	Difficulty    int     `json:"difficulty"`
	Width         int     `json:"width"`
	Height        int     `json:"height"`
	Cells         []Cell  `json:"cells"`
	Entries       []Entry `json:"entries"`
}

// CellAt returns the cell at (row, col) and whether it is inside the grid.
func (p *Puzzle) CellAt(row, col int) (Cell, bool) {
	if row < 0 || col < 0 || row >= p.Height || col >= p.Width {
		return Cell{}, false
	}
	return p.Cells[row*p.Width+col], true
}

// Index is assets/puzzles/index.json.
type Index struct {
	SchemaVersion int          `json:"schemaVersion"`
	Themes        []IndexTheme `json:"themes"`
	DailyPool     []string     `json:"dailyPool"`
}

// IndexTheme lists a theme and its puzzles, in display order.
type IndexTheme struct {
	ID          string        `json:"id"`
	Name        string        `json:"name"`
	Description string        `json:"description"`
	Puzzles     []IndexPuzzle `json:"puzzles"`
}

// IndexPuzzle points to a puzzle file.
type IndexPuzzle struct {
	ID         string `json:"id"`
	Format     Format `json:"format"`
	Difficulty int    `json:"difficulty"`
	Path       string `json:"path"`
}
