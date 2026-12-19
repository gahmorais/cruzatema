// Package layout places words on a grid by depth-first search with
// backtracking.
//
// Placements keep two invariants that make every run of letters exactly one
// word: the squares just before and after a word stay empty, and every new
// letter has empty squares on both sides across the word's direction. Each
// word after the first must cross a placed word, so the layout is connected.
package layout

import (
	"errors"
	"math/rand/v2"
	"slices"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/puzzle"
)

// ErrTooFewWords is returned when no layout reaches Options.MinWords.
var ErrTooFewWords = errors.New("could not place enough words")

// Word is a candidate answer.
type Word struct {
	Answer string
	// Penalty ranks words of equal crossings: lower is preferred (for
	// example, words already used in other puzzles of the theme).
	Penalty int
}

// Options bounds the search.
type Options struct {
	Width, Height int
	// Target stops the search as soon as this many words are placed.
	Target int
	// MinWords is the least acceptable result.
	MinWords int
	// Branch is how many words are tried at each step (default 3).
	Branch int
	// Budget is the maximum number of search nodes (default 20000).
	Budget int
	// Patience stops the search after this many nodes without a better
	// layout (default 5000).
	Patience int
}

// Placement is a word placed on the grid.
type Placement struct {
	Word      int // index in the input slice
	Row, Col  int
	Direction puzzle.Direction
}

// Layout is the best arrangement found, cropped to its bounding box.
type Layout struct {
	Width, Height int
	Placements    []Placement
}

var directions = [...]puzzle.Direction{puzzle.Across, puzzle.Down}

type search struct {
	opt      Options
	words    []Word
	rank     []int // random tie-break per word
	letters  []byte
	used     [2][]bool // per direction: square already in a word of that direction
	placed   []Placement
	isPlaced []bool
	nodes    int
	improved int // node of the last better layout
	done     bool
	best     []Placement
	bestKey  [2]int
}

// Build searches for a layout of words in a Width x Height grid. The result
// depends only on the inputs and the state of rng.
func Build(words []Word, opt Options, rng *rand.Rand) (*Layout, error) {
	if opt.Branch <= 0 {
		opt.Branch = 3
	}
	if opt.Budget <= 0 {
		opt.Budget = 20000
	}
	if opt.Patience <= 0 {
		opt.Patience = 5000
	}
	s := &search{
		opt:      opt,
		words:    words,
		rank:     rng.Perm(len(words)),
		letters:  make([]byte, opt.Width*opt.Height),
		isPlaced: make([]bool, len(words)),
	}
	for i := range s.used {
		s.used[i] = make([]bool, opt.Width*opt.Height)
	}
	s.root(rng)
	if len(s.best) < opt.MinWords || len(s.best) == 0 {
		return nil, ErrTooFewWords
	}
	return s.crop(), nil
}

func dirIndex(d puzzle.Direction) int {
	if d == puzzle.Across {
		return 0
	}
	return 1
}

func (s *search) inside(r, c int) bool {
	return r >= 0 && c >= 0 && r < s.opt.Height && c < s.opt.Width
}

func (s *search) letterAt(r, c int) byte {
	if !s.inside(r, c) {
		return 0
	}
	return s.letters[r*s.opt.Width+c]
}

// fit returns how many squares of w at (r, c, d) are already filled, and
// whether the placement keeps the invariants.
func (s *search) fit(w string, r, c int, d puzzle.Direction) (int, bool) {
	dr, dc := d.Delta()
	n := len(w)
	if !s.inside(r, c) || !s.inside(r+dr*(n-1), c+dc*(n-1)) {
		return 0, false
	}
	if s.letterAt(r-dr, c-dc) != 0 || s.letterAt(r+dr*n, c+dc*n) != 0 {
		return 0, false
	}
	crossings := 0
	for i := range n {
		rr, cc := r+dr*i, c+dc*i
		switch l := s.letterAt(rr, cc); {
		case l == w[i]:
			if s.used[dirIndex(d)][rr*s.opt.Width+cc] {
				return 0, false
			}
			crossings++
		case l != 0:
			return 0, false
		case s.letterAt(rr+dc, cc+dr) != 0 || s.letterAt(rr-dc, cc-dr) != 0:
			return 0, false
		}
	}
	if crossings == n {
		return 0, false
	}
	return crossings, true
}

// place writes the word and returns the squares it filled, for undo.
func (s *search) place(p Placement) []int {
	w := s.words[p.Word].Answer
	dr, dc := p.Direction.Delta()
	var filled []int
	for i := range len(w) {
		idx := (p.Row+dr*i)*s.opt.Width + p.Col + dc*i
		if s.letters[idx] == 0 {
			s.letters[idx] = w[i]
			filled = append(filled, idx)
		}
		s.used[dirIndex(p.Direction)][idx] = true
	}
	s.placed = append(s.placed, p)
	s.isPlaced[p.Word] = true
	return filled
}

func (s *search) unplace(p Placement, filled []int) {
	w := s.words[p.Word].Answer
	dr, dc := p.Direction.Delta()
	for i := range len(w) {
		s.used[dirIndex(p.Direction)][(p.Row+dr*i)*s.opt.Width+p.Col+dc*i] = false
	}
	for _, idx := range filled {
		s.letters[idx] = 0
	}
	s.placed = s.placed[:len(s.placed)-1]
	s.isPlaced[p.Word] = false
}

type candidate struct {
	p         Placement
	crossings int
}

// better orders candidates: more crossings, lower penalty, random rank,
// then position, so that the order is total and deterministic.
func (s *search) better(a, b candidate) int {
	if a.crossings != b.crossings {
		return b.crossings - a.crossings
	}
	if pa, pb := s.words[a.p.Word].Penalty, s.words[b.p.Word].Penalty; pa != pb {
		return pa - pb
	}
	if ra, rb := s.rank[a.p.Word], s.rank[b.p.Word]; ra != rb {
		return ra - rb
	}
	if a.p.Row != b.p.Row {
		return a.p.Row - b.p.Row
	}
	if a.p.Col != b.p.Col {
		return a.p.Col - b.p.Col
	}
	return dirIndex(a.p.Direction) - dirIndex(b.p.Direction)
}

// candidates returns the best crossing placement of each unplaced word,
// best words first.
func (s *search) candidates() []candidate {
	byLetter := map[byte][][2]int{}
	for r := range s.opt.Height {
		for c := range s.opt.Width {
			if l := s.letters[r*s.opt.Width+c]; l != 0 {
				byLetter[l] = append(byLetter[l], [2]int{r, c})
			}
		}
	}
	var out []candidate
	for wi, word := range s.words {
		if s.isPlaced[wi] {
			continue
		}
		var best *candidate
		for i := range len(word.Answer) {
			for _, sq := range byLetter[word.Answer[i]] {
				for _, d := range directions {
					dr, dc := d.Delta()
					r, c := sq[0]-dr*i, sq[1]-dc*i
					crossings, ok := s.fit(word.Answer, r, c, d)
					if !ok {
						continue
					}
					cand := candidate{Placement{wi, r, c, d}, crossings}
					if best == nil || s.better(cand, *best) < 0 {
						best = &cand
					}
				}
			}
		}
		if best != nil {
			out = append(out, *best)
		}
	}
	slices.SortFunc(out, s.better)
	return out
}

func (s *search) record() {
	crossings := 0
	for _, p := range s.placed {
		crossings += len(s.words[p.Word].Answer)
	}
	// Total letters placed minus filled squares = crossing squares.
	for _, l := range s.letters {
		if l != 0 {
			crossings--
		}
	}
	key := [2]int{len(s.placed), crossings}
	if key[0] > s.bestKey[0] || (key[0] == s.bestKey[0] && key[1] > s.bestKey[1]) {
		s.bestKey = key
		s.best = slices.Clone(s.placed)
		s.improved = s.nodes
	}
}

func (s *search) dfs() {
	s.nodes++
	if s.done || s.nodes > s.opt.Budget || s.nodes-s.improved > s.opt.Patience {
		return
	}
	s.record()
	if len(s.placed) >= s.opt.Target {
		s.done = true
		return
	}
	cands := s.candidates()
	for _, cand := range cands[:min(len(cands), s.opt.Branch)] {
		filled := s.place(cand.p)
		s.dfs()
		s.unplace(cand.p, filled)
		if s.done {
			return
		}
	}
}

// root tries a few long words as the first, centered word.
func (s *search) root(rng *rand.Rand) {
	order := make([]int, 0, len(s.words))
	for i, w := range s.words {
		if len(w.Answer) <= s.opt.Width {
			order = append(order, i)
		}
	}
	slices.SortFunc(order, func(a, b int) int {
		if la, lb := len(s.words[a].Answer), len(s.words[b].Answer); la != lb {
			return lb - la
		}
		if pa, pb := s.words[a].Penalty, s.words[b].Penalty; pa != pb {
			return pa - pb
		}
		return s.rank[a] - s.rank[b]
	})
	// Pick first words among the longer half, so puzzles vary.
	pool := order[:min(len(order), max(s.opt.Branch, len(order)/2))]
	rng.Shuffle(len(pool), func(i, j int) { pool[i], pool[j] = pool[j], pool[i] })
	for _, wi := range pool[:min(len(pool), s.opt.Branch)] {
		w := s.words[wi].Answer
		p := Placement{Word: wi, Row: s.opt.Height / 2, Col: (s.opt.Width - len(w)) / 2, Direction: puzzle.Across}
		filled := s.place(p)
		s.dfs()
		s.unplace(p, filled)
		if s.done {
			return
		}
	}
}

// crop shifts the best layout to its bounding box.
func (s *search) crop() *Layout {
	minR, minC, maxR, maxC := s.opt.Height, s.opt.Width, -1, -1
	for _, p := range s.best {
		dr, dc := p.Direction.Delta()
		n := len(s.words[p.Word].Answer)
		minR, minC = min(minR, p.Row), min(minC, p.Col)
		maxR, maxC = max(maxR, p.Row+dr*(n-1)), max(maxC, p.Col+dc*(n-1))
	}
	l := &Layout{Width: maxC - minC + 1, Height: maxR - minR + 1}
	for _, p := range s.best {
		p.Row -= minR
		p.Col -= minC
		l.Placements = append(l.Placements, p)
	}
	return l
}
