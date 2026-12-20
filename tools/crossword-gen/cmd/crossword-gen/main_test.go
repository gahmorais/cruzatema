package main

import (
	"bytes"
	"io"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"

	"github.com/gahmorais/cruzatema/tools/crossword-gen/internal/puzzle"
)

const testDataset = "../../testdata/dataset"

func TestParseFlags(t *testing.T) {
	both := []puzzle.Format{puzzle.Americanas, puzzle.Diretas}
	tests := []struct {
		name    string
		args    []string
		want    config
		wantErr string
	}{
		{
			name: "defaults",
			args: []string{"--dataset", "d", "--out", "o"},
			want: config{datasetDir: "d", outDir: "o", seed: 42, count: 5, formats: both, dailyPool: 60, maxUses: 4},
		},
		{
			name: "all flags",
			args: []string{"--dataset", "d", "--out", "o", "--seed", "7", "--count", "2",
				"--formats", "diretas", "--daily-pool", "5", "--theme", "frutas", "--max-uses", "0"},
			want: config{datasetDir: "d", outDir: "o", seed: 7, count: 2,
				formats: []puzzle.Format{puzzle.Diretas}, dailyPool: 5, theme: "frutas"},
		},
		{
			name: "validate only needs just --out",
			args: []string{"--out", "o", "--validate-only"},
			want: config{outDir: "o", seed: 42, count: 5, dailyPool: 60, maxUses: 4, validateOnly: true},
		},
		{name: "missing out", args: []string{"--dataset", "d"}, wantErr: "--out"},
		{name: "missing dataset", args: []string{"--out", "o"}, wantErr: "--dataset"},
		{name: "bad count", args: []string{"--dataset", "d", "--out", "o", "--count", "0"}, wantErr: "--count"},
		{name: "bad pool", args: []string{"--dataset", "d", "--out", "o", "--daily-pool", "-1"}, wantErr: "--daily-pool"},
		{name: "bad max uses", args: []string{"--dataset", "d", "--out", "o", "--max-uses", "-1"}, wantErr: "--max-uses"},
		{name: "bad format", args: []string{"--dataset", "d", "--out", "o", "--formats", "cripto"}, wantErr: "unknown format"},
		{name: "extra args", args: []string{"--dataset", "d", "--out", "o", "x"}, wantErr: "unexpected"},
		{name: "unknown flag", args: []string{"--nope"}, wantErr: "not defined"},
		{name: "invalid seed", args: []string{"--dataset", "d", "--out", "o", "--seed", "x"}, wantErr: "invalid value"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, err := parseFlags(tt.args, io.Discard)
			if tt.wantErr != "" {
				if err == nil || !strings.Contains(err.Error(), tt.wantErr) {
					t.Fatalf("got %v, want error mentioning %q", err, tt.wantErr)
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(got, tt.want) {
				t.Errorf("parseFlags() = %+v, want %+v", got, tt.want)
			}
		})
	}
}

func TestRunGeneratesAndValidates(t *testing.T) {
	out := t.TempDir()
	// A stale file from a previous run must disappear.
	stale := filepath.Join(out, "velho", "velho-001.json")
	if err := os.MkdirAll(filepath.Dir(stale), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(stale, []byte("{}"), 0o644); err != nil {
		t.Fatal(err)
	}

	var stdout, stderr bytes.Buffer
	args := []string{"--dataset", testDataset, "--out", out, "--count", "1", "--daily-pool", "3"}
	if err := run(args, &stdout, &stderr); err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(stdout.String(), "6 puzzles in 1 themes, daily pool of 3") {
		t.Errorf("stdout = %q", stdout.String())
	}
	if !strings.Contains(stderr.String(), "sem-palavras has no words") {
		t.Errorf("stderr = %q", stderr.String())
	}
	if _, err := os.Stat(stale); !os.IsNotExist(err) {
		t.Error("stale puzzle was not removed")
	}

	stdout.Reset()
	if err := run([]string{"--out", out, "--validate-only"}, &stdout, io.Discard); err != nil {
		t.Fatal(err)
	}
	if !strings.HasSuffix(stdout.String(), ": ok\n") {
		t.Errorf("stdout = %q", stdout.String())
	}

	// An unlisted file makes validation fail.
	if err := os.WriteFile(filepath.Join(out, "frutas", "extra.json"), []byte("{}"), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := run([]string{"--out", out, "--validate-only"}, io.Discard, io.Discard); err == nil {
		t.Error("want an error for an unlisted file")
	}
}

func TestRunErrors(t *testing.T) {
	tests := []struct {
		name string
		args []string
	}{
		{"bad flags", []string{"--nope"}},
		{"missing dataset", []string{"--dataset", "nao-existe", "--out", t.TempDir()}},
		{"unknown theme", []string{"--dataset", testDataset, "--out", t.TempDir(), "--theme", "x"}},
		{"nothing to validate", []string{"--out", t.TempDir(), "--validate-only"}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if err := run(tt.args, io.Discard, io.Discard); err == nil {
				t.Error("want an error")
			}
		})
	}
}
