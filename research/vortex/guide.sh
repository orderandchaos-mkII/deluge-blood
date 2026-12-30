#!/bin/sh
# Compose a self-contained, script-free guide from the checked reports.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 2 && test -d "$1" && test ! -e "$2" || {
    echo 'Usage: sh research/vortex/guide.sh REPORT NEW_HTML' >&2; exit 2
}
report=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
case $2 in /*) dst=$2 ;; *) dst=$PWD/$2 ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
set -- "$report" "$here/guide/index.html.in" guide.html "$here/nonlinear/results/pairs.tsv"
if test ! -f "$here/ARCHIVE-SOURCE.sha256"; then
    intervals=$here/../enclosed/intervals
    sh "$intervals/report.sh" tables "$work/intervals"
    set -- "$@" "$work/intervals/medians.tsv" "$intervals/section.html.in"
fi
mkdir guide tools
cp "$here"/guide/*.blood guide/
cp "$here"/../../tools/blood "$here"/../../tools/clang-darwin tools/
printf '%s\n' 'Workspace { members: ["guide"] }' >workspace.blood
tools/blood check
tools/blood --frozen lint
tools/blood --frozen test --engine native --guard --release
tools/blood --frozen build guide.main --opt 2 -o generate
./generate "$@"
test -s guide.html
mv guide.html "$dst"
echo "Guide written to $dst"
