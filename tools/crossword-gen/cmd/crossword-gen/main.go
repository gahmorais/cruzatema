// Command crossword-gen generates and validates CruzaTema puzzles from the
// word dataset. It runs at build time only; the app consumes the JSON output.
package main

import (
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
)

// errNotImplemented is returned until the generation pipeline exists.
var errNotImplemented = errors.New("generation pipeline not implemented yet")

// config holds the parsed command-line options.
type config struct {
	datasetDir string
	outDir     string
	seed       uint64
}

func main() {
	if err := run(os.Args[1:], os.Stderr); err != nil {
		fmt.Fprintln(os.Stderr, "crossword-gen:", err)
		os.Exit(1)
	}
}

func run(args []string, stderr io.Writer) error {
	cfg, err := parseFlags(args, stderr)
	if err != nil {
		return err
	}
	_ = cfg
	return errNotImplemented
}

func parseFlags(args []string, stderr io.Writer) (config, error) {
	var cfg config
	fs := flag.NewFlagSet("crossword-gen", flag.ContinueOnError)
	fs.SetOutput(stderr)
	fs.StringVar(&cfg.datasetDir, "dataset", "", "path to the dataset directory (required)")
	fs.StringVar(&cfg.outDir, "out", "", "output directory for puzzle JSON files (required)")
	fs.Uint64Var(&cfg.seed, "seed", 42, "seed for deterministic generation")
	if err := fs.Parse(args); err != nil {
		return config{}, err
	}
	if cfg.datasetDir == "" {
		return config{}, errors.New("--dataset is required")
	}
	if cfg.outDir == "" {
		return config{}, errors.New("--out is required")
	}
	return cfg, nil
}
