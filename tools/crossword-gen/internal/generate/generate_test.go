package generate

import (
	"bytes"
	"flag"
	"os"
	"path/filepath"
	"reflect"
	"testing"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/dataset"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/puzzle"
)

var update = flag.Bool("update", false, "rewrite the golden files")

const (
	testDataset = "../../testdata/dataset"
	goldenDir   = "../../testdata/golden"
)

var both = []puzzle.Format{puzzle.Americanas, puzzle.Diretas}

func load(t *testing.T) *dataset.Dataset {
	t.Helper()
	ds, err := dataset.Load(testDataset)
	if err != nil {
		t.Fatal(err)
	}
	return ds
}

func TestRunGolden(t *testing.T) {
	res, err := Run(load(t), Config{Seed: 42, Count: 1, Formats: both, DailyPool: 4})
	if err != nil {
		t.Fatal(err)
	}
	files := map[string]any{"index.json": res.Index}
	for _, p := range res.Puzzles {
		files[p.ID+".json"] = p
	}
	if *update {
		old, _ := filepath.Glob(filepath.Join(goldenDir, "*.json"))
		for _, f := range old {
			if err := os.Remove(f); err != nil {
				t.Fatal(err)
			}
		}
	}
	for name, v := range files {
		got, err := Marshal(v)
		if err != nil {
			t.Fatal(err)
		}
		path := filepath.Join(goldenDir, name)
		if *update {
			if err := os.WriteFile(path, got, 0o644); err != nil {
				t.Fatal(err)
			}
			continue
		}
		want, err := os.ReadFile(path)
		if err != nil {
			t.Fatalf("%v (run go test ./internal/generate -update)", err)
		}
		if !bytes.Equal(got, want) {
			t.Errorf("%s differs from the golden file (run go test ./internal/generate -update if intended)", name)
		}
	}
	golden, _ := filepath.Glob(filepath.Join(goldenDir, "*.json"))
	if !*update && len(golden) != len(files) {
		t.Errorf("%d golden files, %d generated", len(golden), len(files))
	}
}

func TestRunIsDeterministic(t *testing.T) {
	cfg := Config{Seed: 7, Count: 2, Formats: both, DailyPool: 5}
	a, errA := Run(load(t), cfg)
	b, errB := Run(load(t), cfg)
	if errA != nil || errB != nil {
		t.Fatal(errA, errB)
	}
	if !reflect.DeepEqual(a, b) {
		t.Fatal("same seed gave different output")
	}
	cfg.Seed = 8
	c, err := Run(load(t), cfg)
	if err != nil {
		t.Fatal(err)
	}
	if reflect.DeepEqual(a.Puzzles, c.Puzzles) {
		t.Error("different seeds gave the same puzzles")
	}
}

func TestRunShape(t *testing.T) {
	res, err := Run(load(t), Config{Seed: 1, Count: 2, Formats: both, DailyPool: 100})
	if err != nil {
		t.Fatal(err)
	}
	if len(res.Puzzles) != 2*2*3 {
		t.Fatalf("got %d puzzles, want 12", len(res.Puzzles))
	}
	if len(res.Index.Themes) != 1 || res.Index.Themes[0].ID != "frutas" {
		t.Fatalf("themes without words must be skipped: %+v", res.Index.Themes)
	}
	if len(res.Index.DailyPool) != 12 {
		t.Errorf("daily pool = %d, want all 12 puzzles", len(res.Index.DailyPool))
	}
	for i, p := range res.Puzzles {
		entry := res.Index.Themes[0].Puzzles[i]
		if entry.ID != p.ID || entry.Path != "frutas/"+p.ID+".json" {
			t.Errorf("index entry %+v does not match %s", entry, p.ID)
		}
		w, h := size(p.Format, p.Difficulty)
		if p.Format == puzzle.Diretas {
			w, h = w+1, h+1
		}
		if p.Width > w || p.Height > h {
			t.Errorf("%s is %dx%d, max %dx%d", p.ID, p.Width, p.Height, w, h)
		}
		if p.Format == puzzle.Diretas && !hasClueCells(p) {
			t.Errorf("%s has no clue cells", p.ID)
		}
	}
}

func hasClueCells(p *puzzle.Puzzle) bool {
	for _, c := range p.Cells {
		if c.T == puzzle.CellClue {
			return true
		}
	}
	return false
}

func TestRunVariesWords(t *testing.T) {
	res, err := Run(load(t), Config{Seed: 3, Count: 3, Formats: []puzzle.Format{puzzle.Americanas}})
	if err != nil {
		t.Fatal(err)
	}
	// The first three puzzles share a difficulty; the usage penalty should
	// make them differ.
	if reflect.DeepEqual(res.Puzzles[0].Entries, res.Puzzles[1].Entries) {
		t.Error("consecutive puzzles are identical")
	}
}

func TestRunThemeFilter(t *testing.T) {
	ds := load(t)
	res, err := Run(ds, Config{Seed: 1, Count: 1, Formats: both, Theme: "sem-palavras"})
	if err != nil {
		t.Fatal(err)
	}
	if len(res.Puzzles) != 0 {
		t.Errorf("got %d puzzles for a theme without words", len(res.Puzzles))
	}
	if _, err := Run(ds, Config{Seed: 1, Count: 1, Formats: both, Theme: "nao-existe"}); err == nil {
		t.Error("want an error for an unknown theme")
	}
}

func TestRunFailsWithTooFewWords(t *testing.T) {
	ds := &dataset.Dataset{
		Themes: []dataset.Theme{{ID: "mini", Name: "Mini"}},
		Words: map[string][]dataset.Word{"mini": {
			{Answer: "UVA", Clue: "x", Difficulty: 1},
			{Answer: "KIWI", Clue: "y", Difficulty: 1},
		}},
	}
	if _, err := Run(ds, Config{Seed: 1, Count: 1, Formats: both}); err == nil {
		t.Error("want an error when no puzzle can be built")
	}
}

func TestMaxUses(t *testing.T) {
	maxUse := func(cfg Config) int {
		t.Helper()
		res, err := Run(load(t), cfg)
		if err != nil {
			t.Fatal(err)
		}
		uses := map[string]int{}
		top := 0
		for _, p := range res.Puzzles {
			for _, e := range p.Entries {
				uses[e.Answer]++
				top = max(top, uses[e.Answer])
			}
		}
		return top
	}
	cfg := Config{Seed: 42, Count: 3, Formats: both}
	uncapped := maxUse(cfg)
	cfg.MaxUses = 3
	capped := maxUse(cfg)
	if capped >= uncapped {
		t.Errorf("cap did not spread words: most used word in %d puzzles, %d without cap", capped, uncapped)
	}
	// A cap too small to lay out a grid is raised until one fits.
	cfg.MaxUses = 1
	if got := maxUse(cfg); got <= 1 {
		t.Errorf("most used word in %d puzzles; want the cap raised to reuse words", got)
	}
}
