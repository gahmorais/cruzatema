// Package dataset reads the word lists in dataset/: themes.yaml and one
// words/<theme>.csv per theme (palavra;dica;dificuldade;fonte).
package dataset

import (
	"encoding/csv"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/normalize"
	"go.yaml.in/yaml/v3"
)

// Theme is one entry of themes.yaml.
type Theme struct {
	ID          string `yaml:"id"`
	Name        string `yaml:"name"`
	Description string `yaml:"description"`
}

// Word is one line of a theme CSV.
type Word struct {
	Raw        string // as written in the CSV, with accents
	Answer     string // normalized
	Clue       string
	Difficulty int
	Source     string
	Line       int
}

// Dataset is the loaded dataset. Words holds only themes that have a CSV.
type Dataset struct {
	Themes []Theme
	Words  map[string][]Word
}

// header is the required first line of every CSV.
var header = []string{"palavra", "dica", "dificuldade", "fonte"}

var themeID = regexp.MustCompile(`^[a-z0-9]+(-[a-z0-9]+)*$`)

// Load reads dir/themes.yaml and dir/words/<id>.csv for each theme.
// Themes without a CSV are kept with no words.
func Load(dir string) (*Dataset, error) {
	themes, err := LoadThemes(filepath.Join(dir, "themes.yaml"))
	if err != nil {
		return nil, err
	}
	ds := &Dataset{Themes: themes, Words: map[string][]Word{}}
	for _, t := range themes {
		words, err := LoadWords(filepath.Join(dir, "words", t.ID+".csv"))
		if errors.Is(err, os.ErrNotExist) {
			continue
		}
		if err != nil {
			return nil, err
		}
		ds.Words[t.ID] = words
	}
	return ds, nil
}

// LoadThemes reads and checks themes.yaml.
func LoadThemes(path string) ([]Theme, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	var doc struct {
		Themes []Theme `yaml:"themes"`
	}
	dec := yaml.NewDecoder(strings.NewReader(string(data)))
	dec.KnownFields(true)
	if err := dec.Decode(&doc); err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	seen := map[string]bool{}
	var errs []error
	for i, t := range doc.Themes {
		switch {
		case !themeID.MatchString(t.ID):
			errs = append(errs, fmt.Errorf("%s: theme %d: invalid id %q", path, i+1, t.ID))
		case seen[t.ID]:
			errs = append(errs, fmt.Errorf("%s: duplicate theme %q", path, t.ID))
		case strings.TrimSpace(t.Name) == "":
			errs = append(errs, fmt.Errorf("%s: theme %q has no name", path, t.ID))
		}
		seen[t.ID] = true
	}
	if len(doc.Themes) == 0 {
		errs = append(errs, fmt.Errorf("%s: no themes", path))
	}
	if err := errors.Join(errs...); err != nil {
		return nil, err
	}
	return doc.Themes, nil
}

// LoadWords reads and checks one theme CSV. Every problem is reported,
// with its line number.
func LoadWords(path string) ([]Word, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer func() { _ = f.Close() }() // read-only: nothing to flush
	return parseWords(f, path)
}

func parseWords(r io.Reader, name string) ([]Word, error) {
	reader := csv.NewReader(r)
	reader.Comma = ';'
	reader.FieldsPerRecord = len(header)
	reader.ReuseRecord = false

	first, err := reader.Read()
	if err != nil {
		return nil, fmt.Errorf("%s: reading header: %w", name, err)
	}
	if strings.Join(first, ";") != strings.Join(header, ";") {
		return nil, fmt.Errorf("%s: header must be %q", name, strings.Join(header, ";"))
	}

	var words []Word
	var errs []error
	seen := map[string]int{}
	for {
		record, err := reader.Read()
		if errors.Is(err, io.EOF) {
			break
		}
		line, _ := reader.FieldPos(0)
		if err != nil {
			errs = append(errs, fmt.Errorf("%s: %w", name, err))
			continue
		}
		w, err := parseWord(record, line)
		if err != nil {
			errs = append(errs, fmt.Errorf("%s:%d: %w", name, line, err))
			continue
		}
		if prev, dup := seen[w.Answer]; dup {
			errs = append(errs, fmt.Errorf("%s:%d: %s repeats line %d", name, line, w.Answer, prev))
			continue
		}
		seen[w.Answer] = line
		words = append(words, w)
	}
	if err := errors.Join(errs...); err != nil {
		return nil, err
	}
	return words, nil
}

func parseWord(record []string, line int) (Word, error) {
	raw, clue := strings.TrimSpace(record[0]), strings.TrimSpace(record[1])
	answer, err := normalize.Answer(raw)
	if err != nil {
		return Word{}, fmt.Errorf("word %q: %w", raw, err)
	}
	if len(answer) < 2 {
		return Word{}, fmt.Errorf("word %q is too short", raw)
	}
	if clue == "" {
		return Word{}, fmt.Errorf("word %q has no clue", raw)
	}
	difficulty, err := strconv.Atoi(strings.TrimSpace(record[2]))
	if err != nil || difficulty < 1 || difficulty > 3 {
		return Word{}, fmt.Errorf("word %q: difficulty must be 1, 2 or 3", raw)
	}
	source := strings.TrimSpace(record[3])
	if source == "" {
		return Word{}, fmt.Errorf("word %q has no source", raw)
	}
	return Word{Raw: raw, Answer: answer, Clue: clue, Difficulty: difficulty, Source: source, Line: line}, nil
}
