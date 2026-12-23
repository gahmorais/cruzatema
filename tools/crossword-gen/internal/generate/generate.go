// Package generate turns the dataset into puzzles and the index.
package generate

import (
	"bytes"
	"encoding/json"
	"fmt"
	"hash/fnv"
	"math/rand/v2"
	"slices"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/dataset"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/layout"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/puzzle"
)

// Config selects what to generate.
type Config struct {
	Seed uint64
	// Count is the number of puzzles per theme, format and difficulty.
	Count   int
	Formats []puzzle.Format
	// DailyPool is the size of the daily-challenge pool (capped at the
	// number of puzzles).
	DailyPool int
	// Theme, if set, limits generation to one theme.
	Theme string
	// MaxUses caps how many puzzles of a theme may use the same word, so
	// short words that cross easily (siglas, RA, EMA) do not fill every
	// grid. A puzzle that cannot be laid out within the cap is retried with
	// the cap one higher, until the whole pool is allowed. 0 means no cap.
	MaxUses int
}

// Result is the generated content.
type Result struct {
	Puzzles []*puzzle.Puzzle
	Index   *puzzle.Index
}

// size is the search area for a format and difficulty. Diretas leave room
// for one row and one column of clue squares (final 11 x 13..17).
func size(f puzzle.Format, difficulty int) (w, h int) {
	if f == puzzle.Americanas {
		side := []int{9, 11, 13}[difficulty-1]
		return side, side
	}
	return 10, []int{12, 14, 16}[difficulty-1]
}

// targetWords is how many words a layout aims for, about one per seven
// squares; at least 60% of it is required.
func targetWords(w, h int) (target, minimum int) {
	target = w * h / 7
	return target, target * 6 / 10
}

func streamOf(parts ...string) uint64 {
	h := fnv.New64a()
	for _, p := range parts {
		h.Write([]byte(p))
		h.Write([]byte{0})
	}
	return h.Sum64()
}

// Run generates every puzzle and the index. Output depends only on the
// dataset and cfg.
func Run(ds *dataset.Dataset, cfg Config) (*Result, error) {
	res := &Result{Index: &puzzle.Index{SchemaVersion: puzzle.SchemaVersion, Themes: []puzzle.IndexTheme{}, DailyPool: []string{}}}
	found := cfg.Theme == ""
	for _, theme := range ds.Themes {
		if cfg.Theme != "" && theme.ID != cfg.Theme {
			continue
		}
		found = true
		words := ds.Words[theme.ID]
		if len(words) == 0 {
			continue
		}
		puzzles, err := themePuzzles(theme, words, cfg)
		if err != nil {
			return nil, err
		}
		entry := puzzle.IndexTheme{ID: theme.ID, Name: theme.Name, Description: theme.Description}
		for _, p := range puzzles {
			entry.Puzzles = append(entry.Puzzles, puzzle.IndexPuzzle{
				ID: p.ID, Format: p.Format, Difficulty: p.Difficulty,
				Path: theme.ID + "/" + p.ID + ".json",
			})
		}
		res.Puzzles = append(res.Puzzles, puzzles...)
		res.Index.Themes = append(res.Index.Themes, entry)
	}
	if !found {
		return nil, fmt.Errorf("theme %q is not in themes.yaml", cfg.Theme)
	}
	res.Index.DailyPool = dailyPool(res.Puzzles, cfg)
	return res, nil
}

func themePuzzles(theme dataset.Theme, words []dataset.Word, cfg Config) ([]*puzzle.Puzzle, error) {
	uses := map[string]int{}
	var out []*puzzle.Puzzle
	seq := 0
	for difficulty := 1; difficulty <= 3; difficulty++ {
		var pool []dataset.Word
		for _, w := range words {
			if w.Difficulty <= difficulty {
				pool = append(pool, w)
			}
		}
		slices.SortFunc(pool, func(a, b dataset.Word) int { return cmpString(a.Answer, b.Answer) })
		for _, format := range cfg.Formats {
			for range cfg.Count {
				seq++
				id := fmt.Sprintf("%s-%03d", theme.ID, seq)
				p, err := buildCapped(id, theme.ID, format, difficulty, pool, uses, cfg)
				if err != nil {
					return nil, err
				}
				for _, e := range p.Entries {
					uses[e.Answer]++
				}
				out = append(out, p)
			}
		}
	}
	return out, nil
}

// buildCapped builds a puzzle from the words used fewer than cfg.MaxUses
// times, raising the cap one at a time while the layout fails.
func buildCapped(id, theme string, format puzzle.Format, difficulty int, pool []dataset.Word, uses map[string]int, cfg Config) (*puzzle.Puzzle, error) {
	if cfg.MaxUses <= 0 {
		return build(id, theme, format, difficulty, pool, uses, cfg.Seed)
	}
	for limit := cfg.MaxUses; ; limit++ {
		words := fresh(pool, uses, limit)
		p, err := build(id, theme, format, difficulty, words, uses, cfg.Seed)
		if err == nil || len(words) == len(pool) {
			return p, err
		}
	}
}

// fresh returns the words of pool used fewer than maxUses times; all of
// pool when maxUses is 0.
func fresh(pool []dataset.Word, uses map[string]int, maxUses int) []dataset.Word {
	if maxUses <= 0 {
		return pool
	}
	var out []dataset.Word
	for _, w := range pool {
		if uses[w.Answer] < maxUses {
			out = append(out, w)
		}
	}
	return out
}

func cmpString(a, b string) int {
	switch {
	case a < b:
		return -1
	case a > b:
		return 1
	}
	return 0
}

func build(id, theme string, format puzzle.Format, difficulty int, pool []dataset.Word, uses map[string]int, seed uint64) (*puzzle.Puzzle, error) {
	w, h := size(format, difficulty)
	target, minimum := targetWords(w, h)
	candidates := make([]layout.Word, len(pool))
	for i, word := range pool {
		// Prefer words not used yet in the theme and words of the
		// puzzle's own difficulty.
		candidates[i] = layout.Word{Answer: word.Answer, Penalty: 2*uses[word.Answer] + difficulty - word.Difficulty}
	}
	rng := rand.New(rand.NewPCG(seed, streamOf(id)))
	l, err := layout.Build(candidates, layout.Options{Width: w, Height: h, Target: target, MinWords: minimum}, rng)
	if err != nil {
		return nil, fmt.Errorf("%s (%s, difficulty %d, %d words available): %w", id, format, difficulty, len(pool), err)
	}
	p := render(id, theme, format, difficulty, l, pool)
	return roundTrip(p)
}

// roundTrip marshals and decodes p, so every generated puzzle passes the
// same checks as the app's reader.
func roundTrip(p *puzzle.Puzzle) (*puzzle.Puzzle, error) {
	data, err := Marshal(p)
	if err != nil {
		return nil, err
	}
	decoded, err := puzzle.Decode(data)
	if err != nil {
		return nil, fmt.Errorf("generated puzzle %s is invalid: %w", p.ID, err)
	}
	return decoded, nil
}

// Marshal encodes v as indented JSON without HTML escaping, ending in a
// newline.
func Marshal(v any) ([]byte, error) {
	var buf bytes.Buffer
	enc := json.NewEncoder(&buf)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	if err := enc.Encode(v); err != nil {
		return nil, err
	}
	return buf.Bytes(), nil
}

func dailyPool(puzzles []*puzzle.Puzzle, cfg Config) []string {
	ids := make([]string, len(puzzles))
	for i, p := range puzzles {
		ids[i] = p.ID
	}
	slices.Sort(ids)
	rng := rand.New(rand.NewPCG(cfg.Seed, streamOf("daily-pool")))
	rng.Shuffle(len(ids), func(i, j int) { ids[i], ids[j] = ids[j], ids[i] })
	return ids[:min(len(ids), max(cfg.DailyPool, 0))]
}
