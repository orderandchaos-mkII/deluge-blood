#!/bin/sh
# Compile only the Blood analysis. No historical sources, solvers or network required.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 2 && test ! -e "$2" || {
    echo 'Usage: sh research/vortex/report.sh tables|RAW_DIRECTORY NEW_REPORT' >&2; exit 2
}
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
case "$2" in /*) dst=$2 ;; *) dst=$PWD/$2 ;; esac
sh "$here/inputs.sh" > /dev/null
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
mkdir "$stage/scores" "$stage/out" "$stage/tools"
cp "$here"/analysis/*.blood "$stage/scores/"
cp "$here/../../tools/blood" "$here/../../tools/clang-darwin" "$stage/tools/"
reports="pairs.csv summary.tsv energy.tsv decisions.tsv cube-pairs.csv cube-summary.tsv blend-pairs.csv blend-summary.tsv sampling.tsv paths.csv paths-summary.tsv wave-pairs.csv wave-summary.tsv clock-pairs.csv clock-summary.tsv wave-decisions.tsv accuracy.svg waves.svg settings.tsv"
reports="$reports steps-rotation.csv steps-rotation.tsv steps-water.csv steps-water.tsv steps-decisions.tsv"
if test "$1" = tables; then
    raw=$stage/raw
    mkdir "$raw"
    for f in development reserved paths control dye waves clock steps-rotation steps-water; do
        gzip -dc "$here/results/observations/$f.tsv.gz" > "$raw/$f.tsv"
    done
    for f in timing reference cube blend refinement rss steps-cost; do cp "$here/results/observations/$f.tsv" "$raw/"; done
    (
        cd "$raw"
        if command -v sha256sum >/dev/null; then
            sha256sum -c "$here/results/observations/SHA256SUMS"
        else
            shasum -a 256 -c "$here/results/observations/SHA256SUMS"
        fi
    )
else
    raw=$(CDPATH='' cd "$1" && pwd)
fi
cd "$stage"
printf '%s\n' 'Workspace { members: ["scores"] }' > workspace.blood
tools/blood --version
tools/blood check
tools/blood --frozen lint > lint.txt 2>&1 || { cat lint.txt; exit 1; }
if grep -qv '^ok: 0 lint findings$' lint.txt; then cat lint.txt; exit 1; fi
tools/blood --frozen test --engine native --guard --release
tools/blood --frozen build scores.main --opt 2 -o reduce
timed=no
fine=no
rss=no
cost=no
if test -f "$raw/timing.tsv"; then timed=yes; reports="$reports runtime.tsv"; fi
if test -f "$raw/refinement.tsv"; then fine=yes; reports="$reports refinement.csv"; fi
if test -f "$raw/rss.tsv"; then test "$fine" = yes; rss=yes; fi
if test -f "$raw/steps-cost.tsv"; then cost=yes; reports="$reports steps-cost.tsv"; fi
./reduce "$here/cases" "$raw" out "$timed" "$fine" "$rss" "$cost"
for name in $reports; do
    test -s "out/$name"
    if test "$1" = tables; then cmp "out/$name" "$here/results/$name"; fi
done
if test "$1" = tables; then
    sh "$here/negative.sh" "$stage/reduce" "$here/cases" "$raw"
    # The supplemental reference has its own solver and convergence checks.
    sh "$here/nonlinear/report.sh" "$stage/nonlinear"
    sh "$here/guide.sh" "$stage/out" "$stage/checked-guide.html"
fi
mv out "$dst"
echo "Verified $dst"
