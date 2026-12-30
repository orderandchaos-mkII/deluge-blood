#!/bin/sh
# Recompute the free-boundary reference from the saved clocks and rescore both signs.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 1 && test ! -e "$1" || {
    echo 'Usage: sh research/vortex/nonlinear/report.sh NEW_DIRECTORY' >&2
    exit 2
}
case $1 in /*) dst=$1 ;; *) dst=$PWD/$1 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
mkdir "$stage/raw" "$stage/out" "$stage/surface" "$stage/tools"
verify_hashes() {
    if command -v sha256sum >/dev/null; then sha256sum -c "$1"; else shasum -a 256 -c "$1"; fi
}
cd "$here"
verify_hashes nonlinear/PLAN.sha256
for input in waves clock steps-water; do
    gzip -dc "results/observations/$input.tsv.gz" > "$stage/raw/$input.tsv"
done
grep -E '  (waves|clock|steps-water)[.]tsv$' results/observations/SHA256SUMS > "$stage/checks"
test "$(wc -l < "$stage/checks")" -eq 3
(cd "$stage/raw" && verify_hashes "$stage/checks")
cp nonlinear/*.blood "$stage/surface/"
cp ../../tools/blood ../../tools/clang-darwin "$stage/tools/"
cd "$stage"
printf '%s\n' 'Workspace { members: ["surface"] }' >workspace.blood
tools/blood --version
tools/blood check
tools/blood --frozen lint > lint.txt 2>&1 || { cat lint.txt; exit 1; }
if grep -qv '^ok: 0 lint findings$' lint.txt; then cat lint.txt; exit 1; fi
tools/blood --frozen test --engine native --guard --release
tools/blood --frozen build surface.main --opt 2 -o reference
./reference raw "$here/results" out
for table in signals resolution pairs summary harmonic; do cmp "out/$table.tsv" "$here/nonlinear/results/$table.tsv"; done
mv out "$dst"
echo "Verified nonlinear wave reference in $dst"
