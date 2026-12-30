#!/bin/sh
# Reduce only verified, ordered measurements. No Git checkout or package
# downloads are needed to inspect results saved with this study.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
usage() {
    echo 'Usage: sh research/water/report.sh tables|predict|RAW_DIRECTORY NEW_DIRECTORY' >&2
    echo '       sh research/water/report.sh public|motion RAW_DIRECTORY NEW_DIRECTORY' >&2
    exit 2
}
if test "$#" -eq 3 && { test "$1" = public || test "$1" = motion; }; then
    test -d "$2" || usage
    dest=$3
else
    test "$#" -eq 2 || usage
    test "$1" = tables || test "$1" = predict || { test "$1" != public && test "$1" != motion && test -d "$1"; } || usage
    dest=$2
fi
test ! -e "$dest" && test -d "$(dirname "$dest")" || usage
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
stage=$(CDPATH='' cd "$scratch" && pwd)
mkdir "$stage/tools" "$stage/raw" "$stage/report" "$stage/analysis"
cp "$root/tools/blood" "$root/tools/clang-darwin" "$stage/tools/"
cp "$here"/analysis/*.blood "$here/../balance/analysis/stats.blood" "$here/../balance/analysis/package.blood" "$stage/analysis/"
printf '%s\n' 'Workspace { members: ["analysis"] }' > "$stage/workspace.blood"
for x in base no-jump no-limit no-shift placement response reversal transfer refine \
    impulse-base impulse-inner impulse-local impulse-modes; do
    if test "$1" = predict || test "$1" = public || test "$1" = motion; then break; fi
    if test "$1" = tables; then
        gzip -dc "$here/results/observations/$x.tsv.gz" > "$stage/raw/$x.tsv"
    else
        cp "$1/$x.tsv" "$stage/raw/"
    fi
done
if test "$1" = tables || test "$1" = motion; then
    for x in cases controls; do
        gzip -dc "$here/public/results/$x.tsv.gz" > "$stage/raw/$x.tsv"
    done
    if test "$1" = motion; then
        cp "$2/motion.tsv" "$stage/raw/"
    else
        gzip -dc "$here/public/results/motion.tsv.gz" > "$stage/raw/motion.tsv"
    fi
elif test "$1" = public; then
    cp "$2/cases.tsv" "$2/controls.tsv" "$stage/raw/"
    for x in impulse-base impulse-modes; do
        gzip -dc "$here/results/observations/$x.tsv.gz" > "$stage/raw/$x.tsv"
    done
fi
(
    cd "$stage"
    if test "$1" = tables; then
        (cd raw && if command -v sha256sum >/dev/null; then
            sha256sum -c "$here/results/SHA256SUMS" "$here/public/results/SHA256SUMS" "$here/public/results/MOTION.sha256"
        else
            shasum -a 256 -c "$here/results/SHA256SUMS" "$here/public/results/SHA256SUMS" "$here/public/results/MOTION.sha256"
        fi)
    fi
    tools/blood --version
    tools/blood check
    tools/blood --frozen lint
    tools/blood --frozen test --engine native --guard --release
    tools/blood --frozen build balance.main --opt 2 -o reduce
    case "$1" in
        predict) ./reduce --predict report ;;
        public) ./reduce --public raw report ;;
        motion) ./reduce --motion raw report ;;
        tables) ./reduce raw report; ./reduce --public raw report; ./reduce --motion raw report ;;
        *) ./reduce raw report ;;
    esac
    if test "$1" = tables; then
        ./reduce --compare report "$here/results"
        ./reduce --compare-motion report/crossings.tsv "$here/public/results/crossings.tsv"
        for file in rest.tsv pressure.tsv summary.tsv signs.tsv waves.tsv scales.tsv impulse.svg background.svg; do
            cmp "report/$file" "$here/results/$file"
        done
        for file in groups.tsv settings.tsv pooled.tsv sensitivity.tsv motion-pairs.tsv crossing.svg; do
            cmp "report/$file" "$here/public/results/$file"
        done
    fi
)
mkdir "$dest"
cp "$stage"/report/* "$dest/"
echo "Report written to $dest"
