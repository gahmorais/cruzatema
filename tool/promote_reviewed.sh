#!/usr/bin/env bash
# Moves reviewed lines from dataset/drafts/<theme>.csv to
# dataset/words/<theme>.csv.
#
# A line is reviewed when its source (last column) is no longer
# llm-rascunho: mark it llm-revisada after checking the clue, or autoral if
# you rewrote it. Lines still marked llm-rascunho stay in the draft. When the
# draft has no lines left, it is deleted.
#
# Usage: tool/promote_reviewed.sh <theme> [<theme>...]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
header='palavra;dica;dificuldade;fonte'

if [ "$#" -eq 0 ]; then
  echo "usage: $0 <theme> [<theme>...]" >&2
  exit 2
fi

for theme in "$@"; do
  draft="$root/dataset/drafts/$theme.csv"
  words="$root/dataset/words/$theme.csv"
  if [ ! -f "$draft" ]; then
    echo "$theme: no draft at $draft" >&2
    exit 1
  fi
  if [ "$(head -n 1 "$draft" | tr -d '\r')" != "$header" ]; then
    echo "$theme: draft header must be $header" >&2
    exit 1
  fi
  [ -f "$words" ] || printf '%s\n' "$header" > "$words"

  kept="$(mktemp)"
  promoted=$(awk -F';' -v kept="$kept" -v words="$words" '
    NR == 1 { print > kept; next }
    /^[[:space:]]*$/ { next }
    { sub(/\r$/, "") }
    $NF == "llm-rascunho" { print > kept; next }
    { print >> words; n++ }
    END { print n + 0 }
  ' "$draft")
  remaining=$(($(wc -l < "$kept") - 1))
  if [ "$remaining" -eq 0 ]; then
    rm -f "$draft" "$kept"
  else
    mv "$kept" "$draft"
  fi
  echo "$theme: $promoted promoted to words/, $remaining left in drafts/"
done
echo "Next: generate the puzzles into the app (cd tools/crossword-gen && go run ./cmd/crossword-gen --dataset ../../dataset --out ../../apps/cruzatema/assets/puzzles --seed 42)"
