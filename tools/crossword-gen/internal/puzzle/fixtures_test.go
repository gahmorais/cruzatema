package puzzle

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// fixtures are shared with the app tests (schema/README.md).
const fixtures = "../../../../schema/fixtures"

type expectation struct {
	structurePath string // non-empty: a *StructureError at this path
	semantic      string // non-empty: a *SemanticError with this problem
	version       bool   // ErrUnsupportedVersion
}

var invalidPuzzles = map[string]expectation{
	"unsupported-schema-version": {version: true},
	"missing-entries":            {structurePath: "$.entries"},
	"extra-property":             {structurePath: "$.author"},
	"bad-id":                     {structurePath: "$.id"},
	"unknown-format":             {structurePath: "$.format"},
	"difficulty-out-of-range":    {structurePath: "$.difficulty"},
	"unknown-cell-type":          {structurePath: "$.cells[4].t"},
	"unknown-arrow":              {structurePath: "$.cells[0].clues[0].arrow"},
	"answer-not-normalized":      {structurePath: "$.entries[0].answer"},
	"blank-clue":                 {structurePath: "$.entries[0].clue"},
	"cells-count-mismatch":       {semantic: "cells: expected 9 cells"},
	"entry-outside-grid":         {semantic: "outside the grid"},
	"entry-over-block":           {semantic: "not a letter cell"},
	"crossing-mismatch":          {semantic: "crosses"},
	"uncovered-letter-cell":      {semantic: "belongs to no entry"},
	"duplicate-entry-id":         {semantic: "duplicate entry id"},
	"duplicate-answer":           {semantic: "duplicate answer"},
	"clue-cell-in-americanas":    {semantic: "in an americanas puzzle"},
	"clue-to-unknown-entry":      {semantic: "points to zz"},
	"arrow-mismatch":             {semantic: "does not match"},
	"diretas-entry-without-clue": {semantic: "has 0 clue cells"},
	"run-without-entry":          {semantic: "is not an entry"},
	"entry-not-whole-run":        {semantic: "is not a whole run"},
}

var invalidIndexes = map[string]expectation{
	"unsupported-schema-version": {version: true},
	"daily-unknown-puzzle":       {structurePath: "$.dailyPool[2]"},
	"duplicate-puzzle-id":        {structurePath: "$.themes[1].puzzles[0].id"},
	"duplicate-theme-id":         {structurePath: "$.themes[1].id"},
	"bad-path":                   {structurePath: "$.themes[0].puzzles[0].path"},
	"extra-property":             {structurePath: "$.generatedAt"},
}

func jsonFiles(t *testing.T, dir string) map[string][]byte {
	t.Helper()
	paths, err := filepath.Glob(filepath.Join(dir, "*.json"))
	if err != nil || len(paths) == 0 {
		t.Fatalf("no fixtures in %s: %v", dir, err)
	}
	files := map[string][]byte{}
	for _, path := range paths {
		data, err := os.ReadFile(path)
		if err != nil {
			t.Fatal(err)
		}
		files[strings.TrimSuffix(filepath.Base(path), ".json")] = data
	}
	return files
}

func check(t *testing.T, err error, want expectation) {
	t.Helper()
	var se *StructureError
	var me *SemanticError
	switch {
	case want.version:
		if !errors.Is(err, ErrUnsupportedVersion) {
			t.Fatalf("got %v, want unsupported version", err)
		}
	case want.structurePath != "":
		if !errors.As(err, &se) || se.Path != want.structurePath {
			t.Fatalf("got %v, want structure error at %s", err, want.structurePath)
		}
	default:
		if !errors.As(err, &me) {
			t.Fatalf("got %v, want semantic error %q", err, want.semantic)
		}
		for _, p := range me.Problems {
			if strings.Contains(p, want.semantic) {
				return
			}
		}
		t.Fatalf("problems %q do not mention %q", me.Problems, want.semantic)
	}
}

func TestValidPuzzleFixtures(t *testing.T) {
	for name, data := range jsonFiles(t, filepath.Join(fixtures, "valid")) {
		t.Run(name, func(t *testing.T) {
			p, err := Decode(data)
			if err != nil {
				t.Fatal(err)
			}
			if !strings.HasPrefix(p.ID, "teste-") {
				t.Errorf("unexpected id %q", p.ID)
			}
		})
	}
}

func TestInvalidPuzzleFixtures(t *testing.T) {
	files := jsonFiles(t, filepath.Join(fixtures, "invalid"))
	if len(files) != len(invalidPuzzles) {
		t.Errorf("%d fixtures, %d expectations: keep them in sync", len(files), len(invalidPuzzles))
	}
	for name, data := range files {
		t.Run(name, func(t *testing.T) {
			want, ok := invalidPuzzles[name]
			if !ok {
				t.Fatalf("no expectation for %s", name)
			}
			_, err := Decode(data)
			check(t, err, want)
		})
	}
}

func TestIndexFixtures(t *testing.T) {
	data, err := os.ReadFile(filepath.Join(fixtures, "index", "valid", "index.json"))
	if err != nil {
		t.Fatal(err)
	}
	idx, err := DecodeIndex(data)
	if err != nil {
		t.Fatal(err)
	}
	if len(idx.Themes) != 2 || len(idx.Themes[0].Puzzles) != 3 || len(idx.DailyPool) != 2 {
		t.Errorf("unexpected index %+v", idx)
	}

	files := jsonFiles(t, filepath.Join(fixtures, "index", "invalid"))
	if len(files) != len(invalidIndexes) {
		t.Errorf("%d fixtures, %d expectations: keep them in sync", len(files), len(invalidIndexes))
	}
	for name, data := range files {
		t.Run(name, func(t *testing.T) {
			want, ok := invalidIndexes[name]
			if !ok {
				t.Fatalf("no expectation for %s", name)
			}
			_, err := DecodeIndex(data)
			check(t, err, want)
		})
	}
}
