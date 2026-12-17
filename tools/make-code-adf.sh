#!/bin/sh
# Build ZEROCODE.ADF (volume name ZeroCode) from the book's code/ folder.
#
#   sh tools/make-code-adf.sh [output.adf]
#
# Needs: xdftool (pip install amitools).
set -eu

HERE=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:-ZEROCODE.ADF}

rm -f "$OUT"
xdftool "$OUT" create + format ZeroCode ffs
for dir in "$HERE"/code/*/; do
    name=$(basename "$dir")
    xdftool "$OUT" makedir "$name"
    for f in "$dir"*; do
        [ -f "$f" ] && xdftool "$OUT" write "$f" "$name/$(basename "$f")"
    done
    for sub in "$dir"*/; do        # e.g. ch05/exercise: the exercise solutions
        [ -d "$sub" ] || continue
        xdftool "$OUT" makedir "$name/$(basename "$sub")"
        for f in "$sub"*; do
            [ -f "$f" ] && xdftool "$OUT" write "$f" "$name/$(basename "$sub")/$(basename "$f")"
        done
    done
done
xdftool "$OUT" list
# A DD floppy holds 880 KB; stop well before it's full.
used=$(xdftool "$OUT" info | awk '/used/ {print $0; exit}')
echo "$used"
echo "Built $OUT"
