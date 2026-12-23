// Command crossword-gen generates and validates CruzaTema puzzles from the
// word dataset. It runs at build time only; the app consumes the JSON output.
//
//	crossword-gen --dataset ../../dataset --out ../../apps/cruzatema/assets/puzzles --seed 42
//	crossword-gen --out ../../apps/cruzatema/assets/puzzles --validate-only
package main

import (
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"strings"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/dataset"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/export"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/generate"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/puzzle"
)

// config holds the parsed command-line options.
type config struct {
	datasetDir   string
	outDir       string
	seed         uint64
	count        int
	formats      []puzzle.Format
	dailyPool    int
	theme        string
	maxUses      int
	validateOnly bool
}

func main() {
	if err := run(os.Args[1:], os.Stdout, os.Stderr); err != nil {
		fmt.Fprintln(os.Stderr, "crossword-gen:", err)
		os.Exit(1)
	}
}

func run(args []string, stdout, stderr io.Writer) error {
	cfg, err := parseFlags(args, stderr)
	if err != nil {
		return err
	}
	if cfg.validateOnly {
		if err := export.Validate(cfg.outDir); err != nil {
			return err
		}
		_, err := fmt.Fprintf(stdout, "%s: ok\n", cfg.outDir)
		return err
	}
	ds, err := dataset.Load(cfg.datasetDir)
	if err != nil {
		return err
	}
	res, err := generate.Run(ds, generate.Config{
		Seed: cfg.seed, Count: cfg.count, Formats: cfg.formats,
		DailyPool: cfg.dailyPool, Theme: cfg.theme, MaxUses: cfg.maxUses,
	})
	if err != nil {
		return err
	}
	for _, t := range ds.Themes {
		if len(ds.Words[t.ID]) == 0 && (cfg.theme == "" || cfg.theme == t.ID) {
			if _, err := fmt.Fprintf(stderr, "warning: theme %s has no words yet; skipped\n", t.ID); err != nil {
				return err
			}
		}
	}
	if err := export.Write(cfg.outDir, res); err != nil {
		return err
	}
	if err := export.Validate(cfg.outDir); err != nil {
		return fmt.Errorf("written output is invalid: %w", err)
	}
	_, err = fmt.Fprintf(stdout, "%d puzzles in %d themes, daily pool of %d, written to %s\n",
		len(res.Puzzles), len(res.Index.Themes), len(res.Index.DailyPool), cfg.outDir)
	return err
}

func parseFlags(args []string, stderr io.Writer) (config, error) {
	var cfg config
	var formats string
	fs := flag.NewFlagSet("crossword-gen", flag.ContinueOnError)
	fs.SetOutput(stderr)
	fs.StringVar(&cfg.datasetDir, "dataset", "", "path to the dataset directory (required unless --validate-only)")
	fs.StringVar(&cfg.outDir, "out", "", "output directory for puzzle JSON files (required)")
	fs.Uint64Var(&cfg.seed, "seed", 42, "seed for deterministic generation")
	fs.IntVar(&cfg.count, "count", 5, "puzzles per theme, format and difficulty")
	fs.StringVar(&formats, "formats", "americanas,diretas", "comma-separated formats to generate")
	fs.IntVar(&cfg.dailyPool, "daily-pool", 60, "size of the daily-challenge pool")
	fs.StringVar(&cfg.theme, "theme", "", "generate only this theme")
	fs.IntVar(&cfg.maxUses, "max-uses", 4, "puzzles of a theme that may use the same word (0 = no cap)")
	fs.BoolVar(&cfg.validateOnly, "validate-only", false, "only validate the content already in --out")
	if err := fs.Parse(args); err != nil {
		return config{}, err
	}
	if fs.NArg() > 0 {
		return config{}, fmt.Errorf("unexpected arguments: %s", strings.Join(fs.Args(), " "))
	}
	if cfg.outDir == "" {
		return config{}, errors.New("--out is required")
	}
	if cfg.validateOnly {
		return cfg, nil
	}
	if cfg.datasetDir == "" {
		return config{}, errors.New("--dataset is required")
	}
	if cfg.count < 1 {
		return config{}, errors.New("--count must be at least 1")
	}
	if cfg.dailyPool < 0 {
		return config{}, errors.New("--daily-pool must not be negative")
	}
	if cfg.maxUses < 0 {
		return config{}, errors.New("--max-uses must not be negative")
	}
	for f := range strings.SplitSeq(formats, ",") {
		switch format := puzzle.Format(strings.TrimSpace(f)); format {
		case puzzle.Americanas, puzzle.Diretas:
			cfg.formats = append(cfg.formats, format)
		default:
			return config{}, fmt.Errorf("unknown format %q", f)
		}
	}
	return cfg, nil
}
