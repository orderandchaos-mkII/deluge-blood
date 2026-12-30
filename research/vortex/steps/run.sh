#!/bin/sh
# Replay a separate settings experiment using only the pristine library.
set -eu
export LC_ALL=C
test "$#" -eq 2 && test -d "$1" && test ! -e "$2" || {
    echo 'Usage: sh research/vortex/steps/run.sh PRISTINE_BIN NEW_DIRECTORY' >&2
    exit 2
}
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
bin=$(CDPATH='' cd "$1" && pwd)
test "$(cat "$bin/variant")" = pristine
for file in challenge half vortex; do test -x "$bin/$file"; done
sh "$here/../inputs.sh" > /dev/null
jobs=${JOBS:-4}
case "$jobs" in *[!0-9]*|0*|'') exit 2 ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
out=$(CDPATH='' cd "$work" && pwd)
export bin out
mkdir "$2"
dst=$(CDPATH='' cd "$2" && pwd)
for group in rotation water; do
    export group
    case "$group" in
        rotation) header=cases; count=257 ;;
        water) header=waves; count=18433 ;;
    esac
    echo "Checking $group on the release with $jobs workers"
    xargs -P "$jobs" -n 6 /bin/sh -c '
        set -eu
        key=$1-$2-$3-$4-$5-$6
        if test "$group" = water; then
            client=$1
            shift
            size=192
        else
            client=vortex
            size=4
        fi
        "$bin/$client" "$@" > "$out/$key"
        test "$(wc -l < "$out/$key")" -eq "$size"
    ' _ < "$here/$group"
    file=$out/steps-$group.tsv
    cp "$here/../$header/header" "$file"
    tr ' ' '-' < "$here/$group" > "$out/order"
    while IFS= read -r key; do cat "$out/$key" >> "$file"; done < "$out/order"
    test "$(wc -l < "$file")" -eq "$count"
    mv "$file" "$dst/"
    wc -l "$dst/steps-$group.tsv"
done
