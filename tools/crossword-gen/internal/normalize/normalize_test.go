package normalize

import (
	"bufio"
	"os"
	"strings"
	"testing"
)

// vectorsPath is shared with the Dart domain tests.
const vectorsPath = "../../../../schema/normalization-vectors.tsv"

func TestAnswerSharedVectors(t *testing.T) {
	f, err := os.Open(vectorsPath)
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = f.Close() }() // read-only: nothing to flush

	n := 0
	scanner := bufio.NewScanner(f)
	for scanner.Scan() {
		line := scanner.Text()
		if strings.HasPrefix(line, "#") {
			continue
		}
		input, want, ok := strings.Cut(line, "\t")
		if !ok {
			t.Fatalf("malformed vector line %q", line)
		}
		n++
		got, err := Answer(input)
		if want == "" {
			if err == nil {
				t.Errorf("Answer(%q) = %q, want invalid", input, got)
			}
			continue
		}
		if err != nil || got != want {
			t.Errorf("Answer(%q) = %q, %v; want %q", input, got, err, want)
		}
	}
	if err := scanner.Err(); err != nil {
		t.Fatal(err)
	}
	if n < 20 {
		t.Fatalf("only %d vectors read", n)
	}
}
