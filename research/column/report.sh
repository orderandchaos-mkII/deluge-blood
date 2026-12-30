#!/bin/sh
# Re-evaluate the column targets using the original clients' text output.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 2 && test ! -e "$2" || {
    echo "Usage: sh research/column/report.sh tables|OBSERVATIONS NEW_DIRECTORY" >&2
    exit 2
}
case $2 in /*) dst=$2 ;; *) dst=$PWD/$2 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
if test "$1" = tables; then
    data=$here/measurements
    (
        cd "$here"
        if command -v sha256sum >/dev/null; then
            sha256sum -c PLAN.sha256
            sha256sum -c SHA256SUMS
        else
            shasum -a 256 -c PLAN.sha256
            shasum -a 256 -c SHA256SUMS
        fi
    )
else
    data=$(CDPATH='' cd "$1" && pwd)
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir station tools out
cp "$here/"*.blood station/
cp "$here/../../tools/blood" "$here/../../tools/clang-darwin" tools/
printf '%s\n' 'Workspace { members: ["station"] }' > workspace.blood
tools/blood --version
tools/blood check
tools/blood --frozen lint > lint.txt 2>&1 || { cat lint.txt; exit 1; }
if grep -qv '^ok: 0 lint findings$' lint.txt; then cat lint.txt; exit 1; fi
tools/blood --frozen test --engine native --guard --release
tools/blood --frozen build station.main --opt 2 -o score
./score "$data" out
test "$(wc -l < out/scores.tsv)" -eq 19
test "$(wc -l < out/closest.tsv)" -eq 7
if test "$1" = tables; then
    cmp out/scores.tsv "$here/scores.tsv"
    cmp out/closest.tsv "$here/closest.tsv"
fi
mv out "$dst"
echo "Verified $dst"
