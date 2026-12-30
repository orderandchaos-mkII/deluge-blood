#!/bin/sh
# Fold all four times into one fully checked sequence before selecting time 2.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
control=
ratio=
if { test "$#" -eq 3 || test "$#" -eq 4; } && test "$1" != tables; then
    control=$(CDPATH='' cd "$3" && pwd)
    if test "$#" -eq 4; then ratio=$(CDPATH='' cd "$4" && pwd); fi
elif test "$#" -ne 2; then
    echo 'Usage: sh report.sh tables NEW_DIRECTORY | MEASUREMENTS NEW_DIRECTORY [CONTROLS [RATIOS]]' >&2; exit 2
fi
test ! -e "$2" || { echo 'Choose a new output directory.' >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
tool=$here/../../../tools/blood
if test "$1" = tables; then
    src=$here/results
    control=$src
    ratio=$src
    (cd "$here"
        for file in CLIENT.sha256 RESULTS.sha256 RESETS.sha256 CONTROL-RESULTS.sha256 \
                    TRIAL.sha256 RATIOS.sha256 RATIO-RESULTS.sha256; do
            if command -v sha256sum >/dev/null; then sha256sum -c "$file"
            else shasum -a 256 -c "$file"; fi
        done
    )
else
    src=$(CDPATH='' cd "$1" && pwd)
fi
test -s "$src/observations.tsv"
mkdir -p "$2"
dst=$(CDPATH='' cd "$2" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cd "$stage"
mkdir scores
cp "$here/scores.blood.in" scores/main.blood
cp "$here/ratio-scores.blood.in" scores/ratio.blood
printf '%s\n' 'Workspace { members: ["scores"] }' > workspace.blood
printf '%s\n' 'Package { name: "scores", entry: "scores.main" }' > scores/package.blood
"$tool" check
"$tool" --frozen lint > lint 2>&1 || { cat lint; exit 1; }
if grep -qv '^ok: 0 lint findings$' lint; then cat lint; exit 1; fi
"$tool" --frozen test --release --guard --engine native
"$tool" --frozen build scores.main --opt 2 -o "$PWD/reduce"
if test -n "$ratio"; then
    ./reduce "$src/observations.tsv" "$dst" "$control/controls.tsv" "$ratio"
elif test -n "$control"; then
    ./reduce "$src/observations.tsv" "$dst" "$control/controls.tsv"
else
    ./reduce "$src/observations.tsv" "$dst"
fi
if test "$1" = tables; then
    for f in medians comparisons control-medians control-pairs ratio-comparison ratio-losses ratio-gates; do
        cmp "$src/$f.tsv" "$dst/$f.tsv"
    done
    echo 'Verified five sets of 480 observations, including the repeated fixed-step controls.'
fi
