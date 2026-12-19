// Package normalize turns dataset words into grid answers.
//
// The rule must match crossword_domain's NormalizedAnswer exactly; both
// sides test against schema/normalization-vectors.tsv.
package normalize

import (
	"errors"
	"strings"
)

// ErrInvalid is returned for input that cannot become an answer.
var ErrInvalid = errors.New("cannot normalize answer")

var accents = map[rune]string{
	'A': "ÁÀÂÃÄáàâãä",
	'E': "ÉÈÊËéèêë",
	'I': "ÍÌÎÏíìîï",
	'O': "ÓÒÔÕÖóòôõö",
	'U': "ÚÙÛÜúùûü",
	'C': "Çç",
	'N': "Ññ",
}

var fold = func() map[rune]rune {
	m := make(map[rune]rune)
	for base, variants := range accents {
		for _, v := range variants {
			m[v] = base
		}
	}
	return m
}()

// ignored separators are dropped: space, hyphen and both apostrophes.
func ignored(r rune) bool {
	return r == ' ' || r == '-' || r == '\'' || r == '’'
}

// Answer normalizes raw: trims it, drops spaces, hyphens and apostrophes,
// uppercases a-z and folds Portuguese accented letters. Any other character,
// or an empty result, gives ErrInvalid.
func Answer(raw string) (string, error) {
	var b strings.Builder
	for _, r := range strings.TrimSpace(raw) {
		switch {
		case ignored(r):
		case r >= 'A' && r <= 'Z':
			b.WriteRune(r)
		case r >= 'a' && r <= 'z':
			b.WriteRune(r - 'a' + 'A')
		default:
			base, ok := fold[r]
			if !ok {
				return "", ErrInvalid
			}
			b.WriteRune(base)
		}
	}
	if b.Len() == 0 {
		return "", ErrInvalid
	}
	return b.String(), nil
}
