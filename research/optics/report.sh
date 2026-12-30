#!/bin/sh
# Recompute image and elapsed-time summaries using the retained rows.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
if test "$#" -eq 3 && { test "$2" = motion || test "$2" = replay || test "$2" = weights; }; then
    src=$(CDPATH='' cd "$3" && pwd)
elif test "$#" -eq 2; then
    src=$(CDPATH='' cd "$2" && pwd)
elif test "$#" -ne 1; then
    echo 'Usage: sh research/optics/report.sh NEW_TABLES [LOCAL_STUDY | motion LOCAL_AQUARIUM | replay LOCAL_TIMES | weights LOCAL_PAIRS]' >&2; exit 2
fi
test ! -e "$1" || { echo 'Choose a new output directory.' >&2; exit 2; }
mkdir -p "$1"
dst=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
tool=$here/../../tools/blood
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cd "$here"
for file in SETUP.sha256 CHOICES.sha256 RESULTS.sha256 EXAMPLES.sha256 materials/PLAN.sha256 materials/RESULTS.sha256 \
            REPEAT.sha256 orbit/PLAN.sha256 orbit/BUFFERS.sha256 STILLS.sha256 tiles/PLAN.sha256 FOLLOWUP.sha256 \
            versions/RESULTS.sha256 motion/PLAN.sha256 motion/RESULTS.sha256 replay/PLAN.sha256 replay/RESULTS.sha256 \
            weights/PLAN.sha256 weights/RESULTS.sha256 guide/TABLES.sha256; do
    if command -v sha256sum >/dev/null; then
        sha256sum -c "$file"
    else
        shasum -a 256 -c "$file"
    fi
done
cd "$stage"
mkdir summary guide
cp "$here"/summary/*.blood summary/
cp "$here"/guide/*.blood guide/
printf '%s\n' 'Workspace { members: ["summary","guide"] }' > workspace.blood
"$tool" check
"$tool" --frozen lint
"$tool" --frozen test --release --guard --engine native
"$tool" --frozen build comparison.main --opt 2 -o "$PWD/reduce"
if test "$#" -eq 3; then
    case "$2" in
        replay|weights) ./reduce "$2" "$here" "$src" "$dst" ;;
        motion) ./reduce motion "$src" "$dst" ;;
    esac
elif test "$#" -eq 2; then
    for shot in break twist; do
        for mode in preview fast standard final detail; do
            name="$shot-3-240-$mode.pfm"
            cmp "$src/orbit-q/$name" "$src/pictures/current/$name"
        done
    done
    ./reduce local "$src" "$dst"
    if test -f "$src/screen.tsv"; then ./reduce tiles "$src/screen.tsv" "$dst"; fi
    if test -f "$src/orbit-b/buffers.tsv"; then
        ./reduce buffers "$src/orbit-b/buffers.tsv" "$src/orbit-q/quality.tsv" "$src/timing.tsv" "$dst"
    fi
else
    ./reduce "$here/results" "$dst"
    ./reduce tiles "$here/tiles/results/screen.tsv" "$dst"
    cmp "$dst/tile-time.tsv" "$here/tiles/results/tile-time.tsv"
    ./reduce stills "$here/results" "$dst"
    ./reduce motion "$here/motion/results" "$dst"
    for f in motion-image.tsv motion-time.tsv; do cmp "$here/motion/results/$f" "$dst/$f"; done
    ./reduce repeat "$here/results/timing.tsv" "$here/results/timing-repeat.tsv" "$dst"
    for study in replay weights; do
        mkdir "$dst/$study"
        ./reduce replay "$here" "$here/$study/results" "$dst/$study"
        for f in camera-ratios.tsv time-summary.tsv motion-time.tsv; do
            cmp "$dst/$study/$f" "$here/$study/results/$f"
        done
    done
    ./reduce weights "$here" "$here/weights/results" "$dst/weights"
    cmp "$dst/weights/weights.tsv" "$here/weights/results/weights.tsv"
    ./reduce orbit "$here/orbit/results/quality.tsv" "$here/orbit/results/timing.tsv" "$here/results/quality-240.tsv" "$dst"
    ./reduce buffers "$here/orbit/results/buffers.tsv" "$here/orbit/results/quality.tsv" "$here/results/timing-repeat.tsv" "$dst"
    for f in image-summary.tsv time-summary.tsv time-repeat.tsv camera-ratios.tsv stills-summary.tsv; do cmp "$here/results/$f" "$dst/$f"; done
    for f in orbit-quality.tsv orbit-time.tsv buffer-time.tsv; do cmp "$here/orbit/results/$f" "$dst/$f"; done
fi
