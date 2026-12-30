#!/bin/sh
# Additional interpolation diagnostic on the unmodified release.
set -eu
export LC_ALL=C
test "$#" -eq 2 && test -x "$1/blend" && test ! -e "$2" || {
    echo 'Usage: sh research/vortex/cube/blend.sh PRISTINE_BIN NEW_TSV' >&2; exit 2
}
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
bin=$(CDPATH='' cd "$1" && pwd)
test "$(cat "$bin/variant")" = pristine
sh "$here/../inputs.sh" > /dev/null
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"$bin/series" "$work" > "$work/checks.tsv"
test "$(wc -l < "$work/checks.tsv")" -eq 9
cp "$here/blend-header" "$work/blend.tsv"
while read -r n seed method; do
    if test "$method" = release; then
        "$bin/blend" "$n" "$seed" "$method" "$work" >> "$work/blend.tsv"
    fi
done < "$here/cases"
test "$(wc -l < "$work/blend.tsv")" -eq 25
mv "$work/blend.tsv" "$2"
