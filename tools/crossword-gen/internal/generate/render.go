package generate

import (
	"fmt"
	"slices"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/dataset"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/layout"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/puzzle"
)

// render builds the puzzle file for a layout. Diretas get one more row
// and/or column when a word starts on the top or left edge, so every word
// has a clue square just before it.
func render(id, theme string, format puzzle.Format, difficulty int, l *layout.Layout, pool []dataset.Word) *puzzle.Puzzle {
	padTop, padLeft := 0, 0
	if format == puzzle.Diretas {
		for _, pl := range l.Placements {
			if pl.Direction == puzzle.Down && pl.Row == 0 {
				padTop = 1
			}
			if pl.Direction == puzzle.Across && pl.Col == 0 {
				padLeft = 1
			}
		}
	}
	p := &puzzle.Puzzle{
		SchemaVersion: puzzle.SchemaVersion,
		ID:            id,
		Theme:         theme,
		Format:        format,
		Difficulty:    difficulty,
		Width:         l.Width + padLeft,
		Height:        l.Height + padTop,
	}
	p.Cells = make([]puzzle.Cell, p.Width*p.Height)
	for i := range p.Cells {
		p.Cells[i] = puzzle.Cell{T: puzzle.CellBlock}
	}

	placements := slices.Clone(l.Placements)
	for i := range placements {
		placements[i].Row += padTop
		placements[i].Col += padLeft
	}
	slices.SortFunc(placements, func(a, b layout.Placement) int {
		if a.Direction != b.Direction {
			return cmpString(string(a.Direction), string(b.Direction))
		}
		if a.Row != b.Row {
			return a.Row - b.Row
		}
		return a.Col - b.Col
	})

	numbers := numberStarts(placements)
	for _, pl := range placements {
		word := pool[pl.Word]
		dr, dc := pl.Direction.Delta()
		for k := range len(word.Answer) {
			p.Cells[(pl.Row+dr*k)*p.Width+pl.Col+dc*k] = puzzle.Cell{T: puzzle.CellLetter}
		}
		p.Entries = append(p.Entries, puzzle.Entry{
			ID:        fmt.Sprintf("%c%d", pl.Direction[0], numbers[[2]int{pl.Row, pl.Col}]),
			Direction: pl.Direction,
			Row:       pl.Row,
			Col:       pl.Col,
			Answer:    word.Answer,
			Clue:      word.Clue,
		})
	}
	if format == puzzle.Diretas {
		addClueCells(p)
	}
	return p
}

// numberStarts numbers start squares row by row, as the app does.
func numberStarts(placements []layout.Placement) map[[2]int]int {
	var starts [][2]int
	seen := map[[2]int]bool{}
	for _, pl := range placements {
		s := [2]int{pl.Row, pl.Col}
		if !seen[s] {
			seen[s] = true
			starts = append(starts, s)
		}
	}
	slices.SortFunc(starts, func(a, b [2]int) int {
		if a[0] != b[0] {
			return a[0] - b[0]
		}
		return a[1] - b[1]
	})
	numbers := map[[2]int]int{}
	for i, s := range starts {
		numbers[s] = i + 1
	}
	return numbers
}

// addClueCells turns the square before each entry into its clue square:
// the left one (arrow right) for across, the upper one (arrow down) for
// down. The layout keeps those squares empty, and at most one across and
// one down entry can share one.
func addClueCells(p *puzzle.Puzzle) {
	for _, e := range p.Entries {
		r, c, arrow := e.Row, e.Col-1, puzzle.ArrowRight
		if e.Direction == puzzle.Down {
			r, c, arrow = e.Row-1, e.Col, puzzle.ArrowDown
		}
		cell := &p.Cells[r*p.Width+c]
		cell.T = puzzle.CellClue
		cell.Clues = append(cell.Clues, puzzle.ClueRef{Entry: e.ID, Arrow: arrow})
	}
}
