// Package export writes generated content to the app's assets folder and
// checks an existing one.
package export

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/generate"
	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/puzzle"
)

const indexFile = "index.json"

// Write replaces the generated content in dir: it deletes index.json and
// the .json files one level below dir (and directories left empty), then
// writes the index and one file per puzzle.
func Write(dir string, res *generate.Result) error {
	if err := clean(dir); err != nil {
		return err
	}
	for _, p := range res.Puzzles {
		if err := writeJSON(filepath.Join(dir, p.Theme, p.ID+".json"), p); err != nil {
			return err
		}
	}
	return writeJSON(filepath.Join(dir, indexFile), res.Index)
}

func clean(dir string) error {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	if err := os.Remove(filepath.Join(dir, indexFile)); err != nil && !errors.Is(err, os.ErrNotExist) {
		return err
	}
	old, err := filepath.Glob(filepath.Join(dir, "*", "*.json"))
	if err != nil {
		return err
	}
	for _, f := range old {
		if err := os.Remove(f); err != nil {
			return err
		}
		// Fails harmlessly while the directory still has other files.
		_ = os.Remove(filepath.Dir(f))
	}
	return nil
}

func writeJSON(path string, v any) error {
	data, err := generate.Marshal(v)
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	return os.WriteFile(path, data, 0o644)
}

// Validate checks dir as the app will read it: the index, every puzzle it
// lists (contract and agreement with the index) and no unlisted files.
func Validate(dir string) error {
	data, err := os.ReadFile(filepath.Join(dir, indexFile))
	if err != nil {
		return err
	}
	idx, err := puzzle.DecodeIndex(data)
	if err != nil {
		return fmt.Errorf("%s: %w", indexFile, err)
	}
	var errs []error
	listed := map[string]bool{}
	for _, theme := range idx.Themes {
		for _, entry := range theme.Puzzles {
			path := filepath.Join(dir, filepath.FromSlash(entry.Path))
			listed[path] = true
			data, err := os.ReadFile(path)
			if err != nil {
				errs = append(errs, err)
				continue
			}
			p, err := puzzle.Decode(data)
			if err != nil {
				errs = append(errs, fmt.Errorf("%s: %w", entry.Path, err))
				continue
			}
			if p.ID != entry.ID || p.Theme != theme.ID || p.Format != entry.Format || p.Difficulty != entry.Difficulty {
				errs = append(errs, fmt.Errorf("%s: does not match its index entry", entry.Path))
			}
		}
	}
	files, err := filepath.Glob(filepath.Join(dir, "*", "*.json"))
	if err != nil {
		return err
	}
	for _, f := range files {
		if !listed[f] {
			errs = append(errs, fmt.Errorf("%s is not listed in %s", f, indexFile))
		}
	}
	return errors.Join(errs...)
}
