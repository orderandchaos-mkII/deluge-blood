#!/bin/sh
set -eu
export LC_ALL=C
test "$#" -eq 2 && test ! -e "$2" || { echo 'Usage: sh research/wave-components/run.sh BIN_DIR NEW_DIRECTORY' >&2; exit 2; }
bin=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
src=$here/../vortex
jobs=${JOBS:-3}
case "$jobs" in 1|2|3|4|5|6|7|8) ;; *) exit 2 ;; esac
mkdir -p "$2"
dst=$(CDPATH='' cd "$2" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
dir=$(CDPATH='' cd "$stage" && pwd)
export bin dir
for mode in release history support drift ab velocity affine fixed unshifted; do
    awk -v m="$mode" '{ print $1,$2,$3,$4,m }' "$src/waves/clock" > "$dir/cases"
    xargs -P "$jobs" -n 5 /bin/sh -c '
        set -eu
        log=$dir/$1-$2-$3-$4-$5
        "$bin/wave" "$@" > "$log"
        test "$(wc -l < "$log")" -eq 192
    ' _ < "$dir/cases"
    cp "$src/waves/header" "$dir/$mode.tsv"
    tr ' ' '-' < "$dir/cases" > "$dir/order"
    while IFS= read -r key; do cat "$dir/$key" >> "$dir/$mode.tsv"; done < "$dir/order"
    test "$(wc -l < "$dir/$mode.tsv")" -eq 6913
    if test "$mode" = release || test "$mode" = history; then
        gzip -cd "$src/results/observations/waves.tsv.gz" > "$dir/saved"
        awk -v name="$mode" 'NR==1 || $5==name' "$dir/saved" > "$dir/expected"
        cmp "$dir/expected" "$dir/$mode.tsv"
    fi
    gzip -n -9 -c "$dir/$mode.tsv" > "$dst/$mode.tsv.gz"
    echo "$mode complete"
done
