#!/bin/sh
# Rerun the history + Laplace arm via the read-only, public solver API.
# Compare every unrounded field at every recorded time.
set -eu
export LC_ALL=C
test "$#" -eq 2 && test ! -e "$2" || { echo 'Usage: sh research/enclosed/run.sh BIN_DIR NEW_DIRECTORY' >&2; exit 2; }
bin=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
study=$here/../vortex
jobs=${JOBS:-3}
case "$jobs" in 1|2|3|4|5|6|7|8) ;; *) exit 2 ;; esac
sh "$study/inputs.sh" > /dev/null
mkdir -p "$2"
dst=$(CDPATH='' cd "$2" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
dir=$(CDPATH='' cd "$stage" && pwd)
export bin dir
mkdir "$dir/fields"
"$bin/series" "$dir/fields" > "$dst/reference.tsv"
for group in reserved cube; do
    if test "$group" = reserved; then
        awk '$3=="history" && $4=="laplace"' "$study/cases/reserved" > "$dir/cases"
        cp "$study/cases/header" "$dst/reserved.tsv"
        test "$(wc -l < "$dir/cases")" -eq 60
        fields=6
    else
        awk '$3=="history"' "$study/cube/cases" > "$dir/cases"
        cp "$study/cube/header" "$dst/cube.tsv"
        test "$(wc -l < "$dir/cases")" -eq 12
        fields=3
    fi
    xargs -P "$jobs" -n "$fields" /bin/sh -c '
        set -eu
        if test "$#" -eq 6; then
            name=$dir/$1-$2-$3-$4-$5-$6
            "$bin/vortex" "$@" > "$name"
            test "$(wc -l < "$name")" -eq 4
        else
            name=$dir/$1-$2-$3
            "$bin/cube" "$@" "$dir/fields" > "$name"
            test "$(wc -l < "$name")" -eq 2
        fi
    ' _ < "$dir/cases"
    tr ' ' '-' < "$dir/cases" > "$dir/order"
    while IFS= read -r key; do cat "$dir/$key" >> "$dst/$group.tsv"; done < "$dir/order"
    wc -l "$dst/$group.tsv"
done
sh "$here/compare.sh" "$dst"
