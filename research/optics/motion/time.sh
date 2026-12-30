#!/bin/sh
# Replay one fixed trajectory with the public API. Remove boot and file costs
# from the recorded intervals. Check both images before accepting each row.
set -eu
export LC_ALL=C
test "$#" -eq 2 && test -d "$1/src" && test ! -e "$2" || { echo 'Usage: sh time.sh BUILDS_AND_FRAMES NEW_OUTPUT' >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
work=$(CDPATH='' cd "$1" && pwd)
src=$work/src
for f in current measure; do test -x "$work/$f"; done
(cd "$src"
    if command -v sha256sum >/dev/null; then sha256sum -c "$here/FRAMES.sha256"
    else shasum -a 256 -c "$here/FRAMES.sha256"; fi
)
cmp "$here/results/reference.tsv" "$src/reference.tsv"
mkdir -p "$2/pictures"
dst=$(CDPATH='' cd "$2" && pwd)
cp "$src/reference.tsv" "$dst/"
"$work/current" "$src" "$dst/pictures" > "$dst/timing.tsv"
test "$(wc -l < "$dst/timing.tsv")" -eq 157
"$work/measure" "$src" "$dst/pictures" > "$dst/quality.tsv"
cmp "$here/results/quality.tsv" "$dst/quality.tsv"
for m in fast detail; do cmp "$here/../examples/aquarium-$m.png" "$dst/pictures/12-$m.png"; done
cmp "$here/../examples/aquarium-mean.png" "$src/12-mean.png"
echo 'Both frame orders match the released recipes and the quality records.'
