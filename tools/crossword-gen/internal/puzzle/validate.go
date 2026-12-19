package puzzle

import "fmt"

type pos struct{ row, col int }

func (p pos) String() string { return fmt.Sprintf("(%d, %d)", p.row, p.col) }

func (p pos) step(d Direction, n int) pos {
	dr, dc := d.Delta()
	return pos{p.row + dr*n, p.col + dc*n}
}

// MinAnswerLength is the shortest allowed answer.
const MinAnswerLength = 2

// Validate checks the semantic rules of schema/README.md that the JSON
// Schema cannot express, returning one message per problem. It mirrors
// Puzzle.validate in crossword_domain.
func Validate(p *Puzzle) []string {
	if len(p.Cells) != p.Width*p.Height {
		return []string{fmt.Sprintf("cells: expected %d cells for %dx%d, got %d",
			p.Width*p.Height, p.Width, p.Height, len(p.Cells))}
	}
	var problems []string
	add := func(format string, args ...any) { problems = append(problems, fmt.Sprintf(format, args...)) }

	isLetter := func(q pos) bool {
		c, ok := p.CellAt(q.row, q.col)
		return ok && c.T == CellLetter
	}

	ids := map[string]bool{}
	answers := map[string]bool{}
	letters := map[pos]byte{}
	used := map[pos]map[Direction]bool{}
	byID := map[string]Entry{}
	for _, e := range p.Entries {
		if ids[e.ID] {
			add("duplicate entry id %s", e.ID)
		}
		ids[e.ID] = true
		byID[e.ID] = e
		if answers[e.Answer] {
			add("duplicate answer %s", e.Answer)
		}
		answers[e.Answer] = true
		if len(e.Answer) < MinAnswerLength {
			add("entry %s: answer too short", e.ID)
		}
		start := pos{e.Row, e.Col}
		for i := range len(e.Answer) {
			q := start.step(e.Direction, i)
			cell, inside := p.CellAt(q.row, q.col)
			if !inside {
				add("entry %s: %s outside the grid", e.ID, q)
				continue
			}
			if cell.T != CellLetter {
				add("entry %s: %s is not a letter cell", e.ID, q)
				continue
			}
			if prev, ok := letters[q]; ok && prev != e.Answer[i] {
				add("entry %s: %s is %c but crosses %c", e.ID, q, e.Answer[i], prev)
			}
			letters[q] = e.Answer[i]
			if used[q] == nil {
				used[q] = map[Direction]bool{}
			}
			if used[q][e.Direction] {
				add("entry %s: %s already used %s", e.ID, q, e.Direction)
			}
			used[q][e.Direction] = true
		}
	}

	problems = append(problems, runProblems(p, isLetter)...)

	clued := map[string]int{}
	for row := range p.Height {
		for col := range p.Width {
			q := pos{row, col}
			cell, _ := p.CellAt(row, col)
			switch cell.T {
			case CellLetter:
				if _, ok := letters[q]; !ok {
					add("letter cell %s belongs to no entry", q)
				}
			case CellClue:
				if p.Format == Americanas {
					add("clue cell %s in an americanas puzzle", q)
					continue
				}
				for _, ref := range cell.Clues {
					clued[ref.Entry]++
					e, ok := byID[ref.Entry]
					if !ok {
						add("clue at %s points to %s", q, ref.Entry)
						continue
					}
					r, c, d := ref.Arrow.Start(row, col)
					if r != e.Row || c != e.Col || d != e.Direction {
						add("clue at %s: arrow %s does not match entry %s", q, ref.Arrow, e.ID)
					}
				}
			}
		}
	}
	if p.Format == Diretas {
		for _, e := range p.Entries {
			if n := clued[e.ID]; n != 1 {
				add("entry %s has %d clue cells, expected 1", e.ID, n)
			}
		}
	}
	return problems
}

// runProblems checks that runs of two or more letter cells and entries
// match one to one (rule 8).
func runProblems(p *Puzzle, isLetter func(pos) bool) []string {
	type key struct {
		d Direction
		q pos
	}
	byStart := map[key]Entry{}
	for _, e := range p.Entries {
		byStart[key{e.Direction, pos{e.Row, e.Col}}] = e
	}
	var problems []string
	for _, d := range []Direction{Across, Down} {
		for row := range p.Height {
			for col := range p.Width {
				q := pos{row, col}
				if !isLetter(q) || isLetter(q.step(d, -1)) {
					continue
				}
				n := 1
				for isLetter(q.step(d, n)) {
					n++
				}
				if n < MinAnswerLength {
					continue
				}
				if e, ok := byStart[key{d, q}]; !ok || len(e.Answer) != n {
					problems = append(problems, fmt.Sprintf(
						"run of %d letters at %s %s is not an entry", n, q, d))
				}
			}
		}
	}
	for _, e := range p.Entries {
		start := pos{e.Row, e.Col}
		if isLetter(start.step(e.Direction, -1)) || isLetter(start.step(e.Direction, len(e.Answer))) {
			problems = append(problems, fmt.Sprintf("entry %s is not a whole run of letters", e.ID))
		}
	}
	return problems
}
