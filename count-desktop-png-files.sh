#!/usr/bin/env bash
# count_desktop_pngs.sh
# Counts PNG files in current working directory (recursively) 
# that are 1440p desktop screenshots or smaller region clips.

set -euo pipefail

# Find all PNGs and check dimensions using identify.
# Desktop/region clips: height <= 1440 AND width <= 2580 (or dual-span 5120)
count=$(fd -e png -t f . -x identify -format "%w %h\n" {} 2>/dev/null | \
  awk '$2 <= 1440 && $1 <= 5120' | wc -l)

echo "Found $count desktop/region PNG file(s) (<= 1440p) in $(pwd)"
