package dataset

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestParseWords(t *testing.T) {
	tests := []struct {
		name    string
		csv     string
		want    []Word
		wantErr []string
	}{
		{
			name: "valid",
			csv:  "palavra;dica;dificuldade;fonte\nSão Paulo;Maior cidade do país;1;autoral\nMaçã;Fruta;2;llm-revisada\n",
			want: []Word{
				{Raw: "São Paulo", Answer: "SAOPAULO", Clue: "Maior cidade do país", Difficulty: 1, Source: "autoral", Line: 2},
				{Raw: "Maçã", Answer: "MACA", Clue: "Fruta", Difficulty: 2, Source: "llm-revisada", Line: 3},
			},
		},
		{name: "bad header", csv: "word;clue;difficulty;source\n", wantErr: []string{"header must be"}},
		{name: "empty file", csv: "", wantErr: []string{"reading header"}},
		{
			name: "every problem is reported",
			csv: "palavra;dica;dificuldade;fonte\n" +
				"R2D2;Robô;1;autoral\n" +
				"A;Letra;1;autoral\n" +
				"Uva; ;1;autoral\n" +
				"Pera;Fruta;4;autoral\n" +
				"Kiwi;Fruta;x;autoral\n" +
				"Figo;Fruta;1; \n" +
				"Caju;Fruta;1;autoral\n" +
				"caju;Outra;2;autoral\n" +
				"Coco;Fruta;1\n",
			wantErr: []string{
				`:2: word "R2D2"`,
				`:3: word "A" is too short`,
				`:4: word "Uva" has no clue`,
				`:5: word "Pera": difficulty`,
				`:6: word "Kiwi": difficulty`,
				`:7: word "Figo" has no source`,
				`:9: CAJU repeats line 8`,
				"wrong number of fields",
			},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, err := parseWords(strings.NewReader(tt.csv), "t.csv")
			if len(tt.wantErr) > 0 {
				if err == nil {
					t.Fatalf("want errors %q, got none", tt.wantErr)
				}
				for _, want := range tt.wantErr {
					if !strings.Contains(err.Error(), want) {
						t.Errorf("error %q does not mention %q", err, want)
					}
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			if len(got) != len(tt.want) {
				t.Fatalf("got %d words, want %d", len(got), len(tt.want))
			}
			for i := range got {
				if got[i] != tt.want[i] {
					t.Errorf("word %d = %+v, want %+v", i, got[i], tt.want[i])
				}
			}
		})
	}
}

func write(t *testing.T, path, content string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, []byte(content), 0o600); err != nil {
		t.Fatal(err)
	}
}

func TestLoadThemes(t *testing.T) {
	tests := []struct {
		name    string
		yaml    string
		wantErr string
	}{
		{name: "valid", yaml: "themes:\n  - id: frutas\n    name: Frutas\n    description: d\n"},
		{name: "bad id", yaml: "themes:\n  - id: Frutas X\n    name: F\n", wantErr: "invalid id"},
		{name: "duplicate", yaml: "themes:\n  - id: a\n    name: A\n  - id: a\n    name: B\n", wantErr: "duplicate theme"},
		{name: "no name", yaml: "themes:\n  - id: a\n", wantErr: "has no name"},
		{name: "no themes", yaml: "themes: []\n", wantErr: "no themes"},
		{name: "unknown field", yaml: "themes:\n  - id: a\n    name: A\n    icon: x\n", wantErr: "icon"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			path := filepath.Join(t.TempDir(), "themes.yaml")
			write(t, path, tt.yaml)
			_, err := LoadThemes(path)
			if tt.wantErr == "" {
				if err != nil {
					t.Fatal(err)
				}
				return
			}
			if err == nil || !strings.Contains(err.Error(), tt.wantErr) {
				t.Fatalf("got %v, want error mentioning %q", err, tt.wantErr)
			}
		})
	}
}

func TestLoad(t *testing.T) {
	dir := t.TempDir()
	write(t, filepath.Join(dir, "themes.yaml"),
		"themes:\n  - id: frutas\n    name: Frutas\n    description: d\n  - id: vazio\n    name: Vazio\n    description: d\n")
	write(t, filepath.Join(dir, "words", "frutas.csv"), "palavra;dica;dificuldade;fonte\nUva;Fruta do vinho;1;teste\n")

	ds, err := Load(dir)
	if err != nil {
		t.Fatal(err)
	}
	if len(ds.Themes) != 2 {
		t.Fatalf("themes = %d", len(ds.Themes))
	}
	if got := ds.Words["frutas"]; len(got) != 1 || got[0].Answer != "UVA" {
		t.Errorf("frutas words = %+v", got)
	}
	if _, ok := ds.Words["vazio"]; ok {
		t.Error("theme without CSV should have no words entry")
	}

	write(t, filepath.Join(dir, "words", "vazio.csv"), "bad\n")
	if _, err := Load(dir); err == nil {
		t.Error("want error for a bad CSV")
	}
	if _, err := Load(filepath.Join(dir, "missing")); err == nil {
		t.Error("want error for a missing dataset")
	}
}
