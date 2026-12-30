#!/bin/sh
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
if test "$#" -lt 2 || test "$#" -gt 3 || test -e "$2" || { test "$1" = tables && test "$#" -ne 2; }; then
    echo 'Usage: sh research/wave-components/report.sh tables|RAW_DIR NEW_TABLES [MODE_GZIP]' >&2
    exit 2
fi
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
mode=
if test "$1" = tables; then
    src=$here/results/observations
    mode=$here/mode/results/observations.tsv.gz
    for dir in "$here" "$here/mode"; do (
        cd "$dir"
        for file in PLAN.sha256 RESULTS.sha256; do
            if command -v sha256sum >/dev/null; then
                sha256sum -c "$file"
            else
                shasum -a 256 -c "$file"
            fi
        done
    ); done
else
    src=$(CDPATH='' cd "$1" && pwd)
    if test "$#" = 3; then
        case "$3" in /*) mode=$3 ;; *) mode=$PWD/$3 ;; esac
        test -f "$mode"
    fi
fi
tool=$here/../../tools/blood
mkdir -p "$2"
dst=$(CDPATH='' cd "$2" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir scores observations
cp "$here"/scores/*.blood scores/
printf '%s\n' 'Workspace { members: ["scores"] }' > workspace.blood
"$tool" check
"$tool" --frozen lint
"$tool" --frozen test --engine native --release --guard
"$tool" --frozen build response.main --opt 2 -o "$PWD/reduce"
gzip -cd "$here/../vortex/results/observations/waves.tsv.gz" > endpoints
for name in release history; do
    awk -v mode="$name" 'NR==1 || $5==mode' endpoints > "observations/$name.tsv"
    if test "$1" != tables; then
        gzip -cd "$src/$name.tsv.gz" > actual
        cmp actual "observations/$name.tsv"
    fi
done
for m in support drift ab velocity affine fixed unshifted; do
    gzip -cd "$src/$m.tsv.gz" > "observations/$m.tsv"
done
for pair in release-support history-affine; do
    cut -f 1-4,6- "observations/${pair%-*}.tsv" > first
    cut -f 1-4,6- "observations/${pair#*-}.tsv" > second
    cmp first second
done
./reduce observations "$here/../vortex/nonlinear/results" "$dst"
if test -n "$mode"; then
    gzip -cd "$mode" > mode.tsv
    ./reduce mode mode.tsv "$dst" "$here/mode/figure.html.in"
    test -s "$dst/wave-comparison.html"
fi
if test "$1" = tables; then
    for file in groups.tsv contrasts.tsv screen.tsv; do cmp "$here/results/$file" "$dst/$file"; done
    for file in mode-pairs.tsv mode-summary.tsv scaling.tsv oscillator.svg; do cmp "$here/mode/results/$file" "$dst/$file"; done
fi
