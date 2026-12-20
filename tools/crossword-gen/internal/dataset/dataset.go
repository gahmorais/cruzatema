// Package dataset reads the word lists in dataset/: themes.yaml, one
// words/<theme>.csv per theme (palavra;dica;dificuldade;fonte) and the
// open sources declared in ATTRIBUTION.md.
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
	"unicode"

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

// MaxAnswerLength is the longest answer: the side of the largest americanas
// grid. Longer words would fit only vertically in the hardest diretas.
const MaxAnswerLength = 13

// Sources accepted without an entry in ATTRIBUTION.md.
const (
	// SourceOwn is a clue written by the team.
	SourceOwn = "autoral"
	// SourceReviewed is an LLM-assisted clue a person reviewed.
	SourceReviewed = "llm-revisada"
	// SourceDraft is an LLM-assisted clue not reviewed yet. Drafts live in
	// dataset/drafts/ and are refused in words/.
	SourceDraft = "llm-rascunho"
)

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
	attributed, err := LoadAttribution(filepath.Join(dir, "ATTRIBUTION.md"))
	if err != nil && !errors.Is(err, os.ErrNotExist) {
		return nil, err
	}
	ds := &Dataset{Themes: themes, Words: map[string][]Word{}}
	var errs []error
	for _, t := range themes {
		path := filepath.Join(dir, "words", t.ID+".csv")
		words, err := LoadWords(path)
		if errors.Is(err, os.ErrNotExist) {
			continue
		}
		if err != nil {
			errs = append(errs, err)
			continue
		}
		if err := checkSources(words, attributed, path); err != nil {
			errs = append(errs, err)
			continue
		}
		ds.Words[t.ID] = words
	}
	if err := errors.Join(errs...); err != nil {
		return nil, err
	}
	return ds, nil
}

// attributionRow is a table row of ATTRIBUTION.md whose first cell is a
// source id in backticks: | `wiktionary-pt` | ... |
var attributionRow = regexp.MustCompile("^\\|\\s*`([a-z0-9]+(?:-[a-z0-9]+)*)`\\s*\\|")

// LoadAttribution returns the source ids declared in ATTRIBUTION.md.
func LoadAttribution(path string) (map[string]bool, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	ids := map[string]bool{}
	for _, line := range strings.Split(string(data), "\n") {
		if m := attributionRow.FindStringSubmatch(strings.TrimSpace(line)); m != nil {
			ids[m[1]] = true
		}
	}
	return ids, nil
}

// checkSources refuses drafts and open sources missing from ATTRIBUTION.md.
func checkSources(words []Word, attributed map[string]bool, name string) error {
	var errs []error
	for _, w := range words {
		switch {
		case w.Source == SourceOwn || w.Source == SourceReviewed || attributed[w.Source]:
		case w.Source == SourceDraft:
			errs = append(errs, fmt.Errorf("%s:%d: %q is an unreviewed draft (%s)", name, w.Line, w.Raw, SourceDraft))
		default:
			errs = append(errs, fmt.Errorf("%s:%d: source %q of %q is not in ATTRIBUTION.md", name, w.Line, w.Source, w.Raw))
		}
	}
	return errors.Join(errs...)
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
	if len(answer) > MaxAnswerLength {
		return Word{}, fmt.Errorf("word %q is longer than %d letters", raw, MaxAnswerLength)
	}
	if clue == "" {
		return Word{}, fmt.Errorf("word %q has no clue", raw)
	}
	if givesAway(clue, answer) {
		return Word{}, fmt.Errorf("clue of %q contains the answer", raw)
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

// givesAway reports whether the answer is written in the clue, as one word
// or as consecutive words ("Estado de São Paulo" gives away SAOPAULO).
func givesAway(clue, answer string) bool {
	tokens := strings.FieldsFunc(clue, func(r rune) bool { return !unicode.IsLetter(r) })
	for i := range tokens {
		joined := ""
		for _, token := range tokens[i:] {
			word, err := normalize.Answer(token)
			if err != nil {
				break
			}
			joined += word
			if joined == answer {
				return true
			}
			if len(joined) >= len(answer) {
				break
			}
		}
	}
	return false
}
