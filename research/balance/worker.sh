#!/bin/sh
# Save one complete TSV per job. Never publish an incomplete row set.
set -eu
export LC_ALL=C
run=$1
shift
case "$1" in
    rest) rows=26 ;;
    turn) rows=2 ;;
    mixref) rows=65 ;;
    mix) rows=17 ;;
    sweep) rows=87 ;;
    scale) rows=7 ;;
    limit) rows=11 ;;
    partial) rows=8 ;;
    shelf) rows=29 ;;
    *) exit 2 ;;
esac
file="$run/data/$(printf '%s\n' "$*" | tr ' ' '-').tsv"
test ! -e "$file" && test ! -e "$file.part" || exit 2
"$run/driver" "$@" > "$file.part"
test "$(wc -l < "$file.part")" -eq "$rows"
mv "$file.part" "$file"
echo "${file##*/}"
