package puzzle

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"regexp"
	"strings"
)

// StructureError reports a field that breaks the JSON Schema.
type StructureError struct {
	Path string
	Msg  string
}

func (e *StructureError) Error() string { return e.Path + ": " + e.Msg }

// ErrUnsupportedVersion is wrapped by errors for an unknown schemaVersion.
var ErrUnsupportedVersion = errors.New("unsupported schemaVersion")

// SemanticError lists the semantic rules a puzzle or index breaks
// (schema/README.md).
type SemanticError struct {
	ID       string
	Problems []string
}

func (e *SemanticError) Error() string {
	return fmt.Sprintf("%s: %s", e.ID, strings.Join(e.Problems, "; "))
}

var (
	slugPattern   = regexp.MustCompile(`^[a-z0-9]+(-[a-z0-9]+)*$`)
	answerPattern = regexp.MustCompile(`^[A-Z]{2,}$`)
	pathPattern   = regexp.MustCompile(`^[a-z0-9-]+/[a-z0-9-]+\.json$`)
)

// maxSide is the largest grid side allowed by the schema.
const maxSide = 21

type object struct {
	m    map[string]any
	path string
}

func fail(path, format string, args ...any) error {
	return &StructureError{Path: path, Msg: fmt.Sprintf(format, args...)}
}

func asObject(v any, path string) (object, error) {
	m, ok := v.(map[string]any)
	if !ok {
		return object{}, fail(path, "expected an object")
	}
	return object{m: m, path: path}, nil
}

func (o object) at(key string) string { return o.path + "." + key }

func (o object) only(keys ...string) error {
	allowed := make(map[string]bool, len(keys))
	for _, k := range keys {
		allowed[k] = true
	}
	var unknown []string
	for k := range o.m {
		if !allowed[k] {
			unknown = append(unknown, k)
		}
	}
	if len(unknown) > 0 {
		return fail(o.at(minString(unknown)), "unknown property")
	}
	return nil
}

func minString(values []string) string {
	least := values[0]
	for _, v := range values[1:] {
		least = min(least, v)
	}
	return least
}

func (o object) get(key string) (any, error) {
	v, ok := o.m[key]
	if !ok {
		return nil, fail(o.at(key), "missing")
	}
	return v, nil
}

func (o object) str(key string) (string, error) {
	v, err := o.get(key)
	if err != nil {
		return "", err
	}
	s, ok := v.(string)
	if !ok {
		return "", fail(o.at(key), "expected a string")
	}
	return s, nil
}

func (o object) slug(key string) (string, error) {
	s, err := o.str(key)
	if err == nil && !slugPattern.MatchString(s) {
		err = fail(o.at(key), "not a valid id: %q", s)
	}
	return s, err
}

func (o object) enum(key string, values ...string) (string, error) {
	s, err := o.str(key)
	if err != nil {
		return "", err
	}
	for _, v := range values {
		if s == v {
			return s, nil
		}
	}
	return "", fail(o.at(key), "%q is not one of %s", s, strings.Join(values, ", "))
}

func (o object) integer(key string, lo, hi int) (int, error) {
	v, err := o.get(key)
	if err != nil {
		return 0, err
	}
	num, ok := v.(json.Number)
	if !ok {
		return 0, fail(o.at(key), "expected an integer")
	}
	n, err := num.Int64()
	if err != nil {
		return 0, fail(o.at(key), "expected an integer")
	}
	if n < int64(lo) || n > int64(hi) {
		return 0, fail(o.at(key), "%d out of range %d..%d", n, lo, hi)
	}
	return int(n), nil
}

func (o object) array(key string, lo, hi int) ([]any, error) {
	v, err := o.get(key)
	if err != nil {
		return nil, err
	}
	items, ok := v.([]any)
	if !ok {
		return nil, fail(o.at(key), "expected an array")
	}
	if len(items) < lo || len(items) > hi {
		return nil, fail(o.at(key), "expected %d..%d items, got %d", lo, hi, len(items))
	}
	return items, nil
}

func itemPath(o object, key string, i int) string { return fmt.Sprintf("%s[%d]", o.at(key), i) }

func parse(data []byte) (object, error) {
	dec := json.NewDecoder(bytes.NewReader(data))
	dec.UseNumber()
	var root any
	if err := dec.Decode(&root); err != nil {
		return object{}, fail("$", "invalid JSON: %v", err)
	}
	if _, err := dec.Token(); !errors.Is(err, io.EOF) {
		return object{}, fail("$", "trailing data after the JSON value")
	}
	o, err := asObject(root, "$")
	if err != nil {
		return object{}, err
	}
	v, err := o.get("schemaVersion")
	if err != nil {
		return object{}, err
	}
	if num, ok := v.(json.Number); !ok || num.String() != "1" {
		return object{}, fmt.Errorf("%w: %v", ErrUnsupportedVersion, v)
	}
	return o, nil
}

const unbounded = 1 << 31

// Decode reads a puzzle file, checking the JSON Schema and then the
// semantic rules. It returns a *StructureError, a *SemanticError or an
// error wrapping ErrUnsupportedVersion.
func Decode(data []byte) (*Puzzle, error) {
	o, err := parse(data)
	if err != nil {
		return nil, err
	}
	p, err := decodeV1(o)
	if err != nil {
		return nil, err
	}
	if problems := Validate(p); len(problems) > 0 {
		return nil, &SemanticError{ID: p.ID, Problems: problems}
	}
	return p, nil
}

func decodeV1(o object) (*Puzzle, error) {
	if err := o.only("schemaVersion", "id", "theme", "format", "difficulty",
		"width", "height", "cells", "entries"); err != nil {
		return nil, err
	}
	p := &Puzzle{SchemaVersion: SchemaVersion}
	var err error
	if p.ID, err = o.slug("id"); err != nil {
		return nil, err
	}
	if p.Theme, err = o.slug("theme"); err != nil {
		return nil, err
	}
	format, err := o.enum("format", string(Diretas), string(Americanas))
	if err != nil {
		return nil, err
	}
	p.Format = Format(format)
	if p.Difficulty, err = o.integer("difficulty", 1, 3); err != nil {
		return nil, err
	}
	if p.Width, err = o.integer("width", 2, maxSide); err != nil {
		return nil, err
	}
	if p.Height, err = o.integer("height", 2, maxSide); err != nil {
		return nil, err
	}
	cells, err := o.array("cells", 4, unbounded)
	if err != nil {
		return nil, err
	}
	for i, raw := range cells {
		cell, err := decodeCell(raw, itemPath(o, "cells", i))
		if err != nil {
			return nil, err
		}
		p.Cells = append(p.Cells, cell)
	}
	entries, err := o.array("entries", 1, unbounded)
	if err != nil {
		return nil, err
	}
	for i, raw := range entries {
		entry, err := decodeEntry(raw, itemPath(o, "entries", i))
		if err != nil {
			return nil, err
		}
		p.Entries = append(p.Entries, entry)
	}
	return p, nil
}

func decodeCell(raw any, path string) (Cell, error) {
	o, err := asObject(raw, path)
	if err != nil {
		return Cell{}, err
	}
	t, err := o.str("t")
	if err != nil {
		return Cell{}, err
	}
	switch t {
	case CellLetter, CellBlock:
		return Cell{T: t}, o.only("t")
	case CellClue:
		if err := o.only("t", "clues"); err != nil {
			return Cell{}, err
		}
		clues, err := o.array("clues", 1, 2)
		if err != nil {
			return Cell{}, err
		}
		cell := Cell{T: t}
		for i, rawRef := range clues {
			ref, err := asObject(rawRef, itemPath(o, "clues", i))
			if err != nil {
				return Cell{}, err
			}
			if err := ref.only("entry", "arrow"); err != nil {
				return Cell{}, err
			}
			entry, err := ref.str("entry")
			if err != nil {
				return Cell{}, err
			}
			if entry == "" {
				return Cell{}, fail(ref.at("entry"), "empty")
			}
			arrow, err := ref.enum("arrow", string(ArrowRight), string(ArrowDown),
				string(ArrowDownThenRight), string(ArrowRightThenDown))
			if err != nil {
				return Cell{}, err
			}
			cell.Clues = append(cell.Clues, ClueRef{Entry: entry, Arrow: Arrow(arrow)})
		}
		return cell, nil
	default:
		return Cell{}, fail(o.at("t"), "unknown cell type %q", t)
	}
}

func decodeEntry(raw any, path string) (Entry, error) {
	o, err := asObject(raw, path)
	if err != nil {
		return Entry{}, err
	}
	if err := o.only("id", "direction", "row", "col", "answer", "clue"); err != nil {
		return Entry{}, err
	}
	var e Entry
	if e.ID, err = o.str("id"); err != nil {
		return Entry{}, err
	}
	if e.ID == "" {
		return Entry{}, fail(o.at("id"), "empty")
	}
	direction, err := o.enum("direction", string(Across), string(Down))
	if err != nil {
		return Entry{}, err
	}
	e.Direction = Direction(direction)
	if e.Row, err = o.integer("row", 0, unbounded); err != nil {
		return Entry{}, err
	}
	if e.Col, err = o.integer("col", 0, unbounded); err != nil {
		return Entry{}, err
	}
	if e.Answer, err = o.str("answer"); err != nil {
		return Entry{}, err
	}
	if !answerPattern.MatchString(e.Answer) {
		return Entry{}, fail(o.at("answer"), "not normalized: %q", e.Answer)
	}
	if e.Clue, err = o.str("clue"); err != nil {
		return Entry{}, err
	}
	if strings.TrimSpace(e.Clue) == "" {
		return Entry{}, fail(o.at("clue"), "blank clue")
	}
	return e, nil
}

// DecodeIndex reads index.json, checking the JSON Schema and that theme and
// puzzle ids are unique and every daily-pool id is listed.
func DecodeIndex(data []byte) (*Index, error) {
	o, err := parse(data)
	if err != nil {
		return nil, err
	}
	if err := o.only("schemaVersion", "themes", "dailyPool"); err != nil {
		return nil, err
	}
	idx := &Index{SchemaVersion: SchemaVersion, Themes: []IndexTheme{}, DailyPool: []string{}}
	themes, err := o.array("themes", 0, unbounded)
	if err != nil {
		return nil, err
	}
	seenThemes := map[string]bool{}
	seenPuzzles := map[string]bool{}
	for i, raw := range themes {
		t, err := decodeIndexTheme(raw, itemPath(o, "themes", i), seenPuzzles)
		if err != nil {
			return nil, err
		}
		if seenThemes[t.ID] {
			return nil, fail(itemPath(o, "themes", i)+".id", "duplicate theme %q", t.ID)
		}
		seenThemes[t.ID] = true
		idx.Themes = append(idx.Themes, t)
	}
	daily, err := o.array("dailyPool", 0, unbounded)
	if err != nil {
		return nil, err
	}
	for i, raw := range daily {
		id, ok := raw.(string)
		if !ok {
			return nil, fail(itemPath(o, "dailyPool", i), "expected a string")
		}
		if !seenPuzzles[id] {
			return nil, fail(itemPath(o, "dailyPool", i), "unknown puzzle %q", id)
		}
		idx.DailyPool = append(idx.DailyPool, id)
	}
	return idx, nil
}

func decodeIndexTheme(raw any, path string, seenPuzzles map[string]bool) (IndexTheme, error) {
	o, err := asObject(raw, path)
	if err != nil {
		return IndexTheme{}, err
	}
	if err := o.only("id", "name", "description", "puzzles"); err != nil {
		return IndexTheme{}, err
	}
	t := IndexTheme{Puzzles: []IndexPuzzle{}}
	if t.ID, err = o.slug("id"); err != nil {
		return IndexTheme{}, err
	}
	if t.Name, err = o.str("name"); err != nil {
		return IndexTheme{}, err
	}
	if t.Description, err = o.str("description"); err != nil {
		return IndexTheme{}, err
	}
	puzzles, err := o.array("puzzles", 0, unbounded)
	if err != nil {
		return IndexTheme{}, err
	}
	for i, rawPuzzle := range puzzles {
		po, err := asObject(rawPuzzle, itemPath(o, "puzzles", i))
		if err != nil {
			return IndexTheme{}, err
		}
		if err := po.only("id", "format", "difficulty", "path"); err != nil {
			return IndexTheme{}, err
		}
		var ip IndexPuzzle
		if ip.ID, err = po.slug("id"); err != nil {
			return IndexTheme{}, err
		}
		format, err := po.enum("format", string(Diretas), string(Americanas))
		if err != nil {
			return IndexTheme{}, err
		}
		ip.Format = Format(format)
		if ip.Difficulty, err = po.integer("difficulty", 1, 3); err != nil {
			return IndexTheme{}, err
		}
		if ip.Path, err = po.str("path"); err != nil {
			return IndexTheme{}, err
		}
		if !pathPattern.MatchString(ip.Path) {
			return IndexTheme{}, fail(po.at("path"), "invalid path %q", ip.Path)
		}
		if seenPuzzles[ip.ID] {
			return IndexTheme{}, fail(po.at("id"), "duplicate puzzle %q", ip.ID)
		}
		seenPuzzles[ip.ID] = true
		t.Puzzles = append(t.Puzzles, ip)
	}
	return t, nil
}
