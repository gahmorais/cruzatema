#!/usr/bin/env bash
# Fails if the line coverage in an lcov file is below a minimum.
# Usage: tool/check_coverage.sh <lcov.info> <min-percent>
set -euo pipefail
lcov="$1"
min="$2"
awk -F'[:,]' -v min="$min" '
  /^DA:/ { total++; if ($3 > 0) hit++ }
  END {
    if (total == 0) { print "no coverage data"; exit 1 }
    pct = 100 * hit / total
    printf "line coverage: %d/%d = %.2f%% (minimum %s%%)\n", hit, total, pct, min
    if (pct < min) exit 1
  }' "$lcov"
