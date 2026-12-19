package main

import (
	"errors"
	"io"
	"testing"
)

func TestParseFlags(t *testing.T) {
	tests := []struct {
		name    string
		args    []string
		want    config
		wantErr bool
	}{
		{
			name: "all flags",
			args: []string{"--dataset", "d", "--out", "o", "--seed", "7"},
			want: config{datasetDir: "d", outDir: "o", seed: 7},
		},
		{
			name: "default seed",
			args: []string{"--dataset", "d", "--out", "o"},
			want: config{datasetDir: "d", outDir: "o", seed: 42},
		},
		{name: "missing dataset", args: []string{"--out", "o"}, wantErr: true},
		{name: "missing out", args: []string{"--dataset", "d"}, wantErr: true},
		{name: "unknown flag", args: []string{"--nope"}, wantErr: true},
		{name: "invalid seed", args: []string{"--dataset", "d", "--out", "o", "--seed", "x"}, wantErr: true},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, err := parseFlags(tt.args, io.Discard)
			if (err != nil) != tt.wantErr {
				t.Fatalf("parseFlags() error = %v, wantErr %v", err, tt.wantErr)
			}
			if !tt.wantErr && got != tt.want {
				t.Errorf("parseFlags() = %+v, want %+v", got, tt.want)
			}
		})
	}
}

func TestRunNotImplemented(t *testing.T) {
	err := run([]string{"--dataset", "d", "--out", "o"}, io.Discard)
	if !errors.Is(err, errNotImplemented) {
		t.Fatalf("run() error = %v, want %v", err, errNotImplemented)
	}
}
