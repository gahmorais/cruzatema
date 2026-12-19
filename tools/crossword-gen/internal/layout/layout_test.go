package layout

import (
	"errors"
	"math/rand/v2"
	"reflect"
	"testing"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/puzzle"
)

var fruits = []string{
	"ABACAXI", "BANANA", "MANGA", "UVA", "PERA", "MACA", "LIMAO", "LARANJA",
	"MELAO", "MELANCIA", "CAJU", "GOIABA", "ACEROLA", "AMORA", "KIWI", "FIGO",
	"CAQUI", "COCO", "ABACATE", "MARACUJA", "PITANGA", "JACA", "GRAVIOLA",
	"CUPUACU", "ACAI", "CEREJA", "AMEIXA", "PESSEGO", "CARAMBOLA", "ROMA",
}

func words(answers ...string) []Word {
	out := make([]Word, len(answers))
	for i, a := range answers {
		out[i] = Word{Answer: a}
	}
	return out
}

// toPuzzle renders a layout as an americanas puzzle so the contract
// validator can check it.
func toPuzzle(l *Layout, ws []Word) *puzzle.Puzzle {
	p := &puzzle.Puzzle{
		SchemaVersion: 1, ID: "t", Theme: "t", Format: puzzle.Americanas,
		Difficulty: 1, Width: l.Width, Height: l.Height,
		Cells: make([]puzzle.Cell, l.Width*l.Height),
	}
	for i := range p.Cells {
		p.Cells[i] = puzzle.Cell{T: puzzle.CellBlock}
	}
	for i, pl := range l.Placements {
		w := ws[pl.Word].Answer
		dr, dc := pl.Direction.Delta()
		for k := range len(w) {
			p.Cells[(pl.Row+dr*k)*l.Width+pl.Col+dc*k] = puzzle.Cell{T: puzzle.CellLetter}
		}
		p.Entries = append(p.Entries, puzzle.Entry{
			ID: string(rune('a' + i)), Direction: pl.Direction,
			Row: pl.Row, Col: pl.Col, Answer: w, Clue: "x",
		})
	}
	return p
}

func TestBuildProducesValidLayouts(t *testing.T) {
	ws := words(fruits...)
	sizes := []struct{ w, h, target int }{{9, 9, 10}, {11, 11, 14}, {13, 13, 18}, {10, 14, 14}}
	for _, size := range sizes {
		for seed := range uint64(15) {
			opt := Options{Width: size.w, Height: size.h, Target: size.target, MinWords: 6}
			l, err := Build(ws, opt, rand.New(rand.NewPCG(seed, 1)))
			if err != nil {
				t.Fatalf("%dx%d seed %d: %v", size.w, size.h, seed, err)
			}
			if l.Width > size.w || l.Height > size.h {
				t.Fatalf("layout %dx%d exceeds %dx%d", l.Width, l.Height, size.w, size.h)
			}
			if problems := puzzle.Validate(toPuzzle(l, ws)); len(problems) > 0 {
				t.Fatalf("%dx%d seed %d: %q", size.w, size.h, seed, problems)
			}
		}
	}
}

func TestBuildIsDeterministic(t *testing.T) {
	ws := words(fruits...)
	opt := Options{Width: 11, Height: 11, Target: 14, MinWords: 6}
	a, errA := Build(ws, opt, rand.New(rand.NewPCG(42, 7)))
	b, errB := Build(ws, opt, rand.New(rand.NewPCG(42, 7)))
	if errA != nil || errB != nil {
		t.Fatal(errA, errB)
	}
	if !reflect.DeepEqual(a, b) {
		t.Fatal("same seed gave different layouts")
	}
	c, err := Build(ws, opt, rand.New(rand.NewPCG(43, 7)))
	if err != nil {
		t.Fatal(err)
	}
	if reflect.DeepEqual(a, c) {
		t.Error("different seeds gave the same layout")
	}
}

func TestBuildUsesEachWordOnce(t *testing.T) {
	ws := words(fruits...)
	l, err := Build(ws, Options{Width: 13, Height: 13, Target: 18, MinWords: 6}, rand.New(rand.NewPCG(1, 1)))
	if err != nil {
		t.Fatal(err)
	}
	seen := map[int]bool{}
	for _, p := range l.Placements {
		if seen[p.Word] {
			t.Fatalf("word %d placed twice", p.Word)
		}
		seen[p.Word] = true
	}
}

func TestBuildPrefersLowPenalty(t *testing.T) {
	ws := words(fruits...)
	for i := range ws {
		ws[i].Penalty = 1
	}
	ws[0].Penalty = 0 // ABACAXI
	l, err := Build(ws, Options{Width: 9, Height: 9, Target: 3, MinWords: 1, Branch: 1}, rand.New(rand.NewPCG(3, 3)))
	if err != nil {
		t.Fatal(err)
	}
	found := false
	for _, p := range l.Placements {
		found = found || p.Word == 0
	}
	if !found {
		t.Error("the only low-penalty word was not used")
	}
}

func TestBuildFailures(t *testing.T) {
	tests := []struct {
		name  string
		words []Word
		opt   Options
	}{
		{"no words", nil, Options{Width: 9, Height: 9, Target: 5, MinWords: 1}},
		{"too long", words("ABACAXIS"), Options{Width: 5, Height: 5, Target: 1, MinWords: 1}},
		{"nothing crosses", words("UVA", "KIWI"), Options{Width: 9, Height: 9, Target: 2, MinWords: 2}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			_, err := Build(tt.words, tt.opt, rand.New(rand.NewPCG(1, 1)))
			if !errors.Is(err, ErrTooFewWords) {
				t.Fatalf("got %v, want ErrTooFewWords", err)
			}
		})
	}
}

func TestBuildRespectsBudget(t *testing.T) {
	ws := words(fruits...)
	l, err := Build(ws, Options{Width: 13, Height: 13, Target: 100, MinWords: 1, Budget: 5}, rand.New(rand.NewPCG(1, 1)))
	if err != nil {
		t.Fatal(err)
	}
	if len(l.Placements) > 5 {
		t.Errorf("placed %d words with a budget of 5 nodes", len(l.Placements))
	}
}

func TestBuildStopsWhenStalled(t *testing.T) {
	ws := words(fruits...)
	opt := Options{Width: 13, Height: 13, Target: 100, MinWords: 1, Patience: 50}
	patient, err := Build(ws, Options{Width: 13, Height: 13, Target: 100, MinWords: 1, Patience: 5000}, rand.New(rand.NewPCG(1, 1)))
	if err != nil {
		t.Fatal(err)
	}
	quick, err := Build(ws, opt, rand.New(rand.NewPCG(1, 1)))
	if err != nil {
		t.Fatal(err)
	}
	if len(quick.Placements) > len(patient.Placements) {
		t.Errorf("less patience placed more words: %d > %d", len(quick.Placements), len(patient.Placements))
	}
}
