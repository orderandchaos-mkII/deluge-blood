#!/bin/sh
# Recreate the numerical data in the release using the current checkout.
# All simulations, statistics and plots are produced by the Blood programs.
set -eu
scope=${2-full}
if [ "$#" -gt 2 ] || [ -z "${1-}" ] || { [ "$scope" != full ] && [ "$scope" != surface ] && [ "$scope" != stability ]; }; then
    echo 'Usage: tools/measure.sh NEW_DIRECTORY [full|surface|stability]' >&2
    exit 2
fi
case "$1" in /*) out=$1 ;; *) out=$PWD/$1 ;; esac
mkdir -p "$(dirname "$out")"
# Never mix two builds or overwrite measurements from another run.
mkdir "$out"
cd "$(dirname "$0")/.."
mkdir -p .work
bin=$(mktemp -d .work/measure.XXXXXXXX)
trap 'rm -rf "$bin"' EXIT

tools/blood check
set -- drops waves
if [ "$scope" = full ]; then set -- "$@" dam showcase; fi
for entry do
    tools/blood --frozen build "$entry.main" --opt 3 -o "$bin/$entry"
done

rows() {
    if [ "$(wc -l < "$1")" -ne "$2" ]; then
        echo "Expected $2 lines in $1" >&2
        exit 1
    fi
}

if [ "$scope" != surface ]; then
    for n in 32 48 64; do
        periods=40
        if [ "$n" = 32 ]; then periods=100; fi
        echo "Four gravity wave layouts at $n cells for $periods periods"
        "$bin/waves" sustained "$n" "$periods" > "$out/sustained-$n.csv"
        rows "$out/sustained-$n.csv" "$((4 * periods + 1))"
    done
    echo 'Marker, width, amplitude and time step controls at 32 cells'
    "$bin/waves" controls > "$out/controls.csv"
    rows "$out/controls.csv" 641
    echo 'Fixed-domain cavities and pairs of separate cylinders'
    "$bin/drops" width > "$out/width.csv"
    rows "$out/width.csv" 41
    "$bin/drops" pair > "$out/pair.csv"
    rows "$out/pair.csv" 433
    echo 'Sustained capillary waves and a mixed gravity and tension wave'
    for n in 16 24 32 48 64; do
        periods=16
        if [ "$n" = 64 ]; then periods=8; fi
        "$bin/waves" cycles "$n" "$periods" capillary > "$out/capillary-$n.csv"
        rows "$out/capillary-$n.csv" "$((periods + 1))"
    done
    "$bin/waves" cycles 32 16 combined > "$out/combined-32.csv"
    rows "$out/combined-32.csv" 17
    if [ "$scope" = stability ]; then
        echo "Stability measurements complete in $out"
        exit 0
    fi
fi

echo 'Free surfaces and pressure checks'
"$bin/waves" pool > "$out/pool.csv"
rows "$out/pool.csv" 13
"$bin/waves" drift > "$out/drift.csv"
rows "$out/drift.csv" 16
"$bin/waves" amplitudes > "$out/amplitudes.csv"
rows "$out/amplitudes.csv" 13
"$bin/waves" sampling > "$out/sampling.csv"
rows "$out/sampling.csv" 73
"$bin/drops" jump > "$out/jump.csv"
rows "$out/jump.csv" 25
"$bin/drops" offsets > "$out/offsets.csv"
rows "$out/offsets.csv" 145
"$bin/drops" fine > "$out/fine.csv"
rows "$out/fine.csv" 21
for n in 6 8 12 16 24; do
    echo "Drops at $n cells per radius"
    "$bin/drops" shapes "$n" > "$out/shapes-$n.csv"
    "$bin/drops" oscillate "$n" > "$out/oscillate-$n.csv"
    "$bin/drops" rest "$n" > "$out/rest-$n.csv"
    rows "$out/shapes-$n.csv" 17
    rows "$out/oscillate-$n.csv" 2
    rows "$out/rest-$n.csv" 5
done
for n in 16 24 32; do
    echo "Eight wave periods at $n cells"
    "$bin/waves" cycles "$n" > "$out/cycles-$n.csv"
    rows "$out/cycles-$n.csv" 25
done
for n in 8 12 16 24 32 48 64; do
    echo "Standing waves at $n cells"
    "$bin/waves" "$n" > "$out/waves-$n.csv"
    rows "$out/waves-$n.csv" 7
done

for n in 32 48 64; do
    echo "Local wave speeds at $n cells"
    "$bin/waves" speeds "$n" > "$out/speeds-$n.csv"
    rows "$out/speeds-$n.csv" 5
    "$bin/waves" cycles "$n" 12 gravity > "$out/gravity-$n.csv"
    rows "$out/gravity-$n.csv" 13
done

if [ "$scope" = surface ]; then
    echo "Free-surface measurements complete in $out"
    exit 0
fi

echo 'Moving image quality'
"$bin/showcase" quality > "$out/quality.csv"
rows "$out/quality.csv" 9

echo 'Column checks with serial and pooled stepping'
mkdir "$out/column"
"$bin/dam" verify full > "$out/validation.txt"
rows "$out/validation.txt" 13
"$bin/dam" span > "$out/span.csv"
rows "$out/span.csv" 7
for n in 12 24 48; do
    echo "Time histories and station errors at $n cells"
    for transfer in 0.98 apic; do
        "$bin/dam" "$n" 120 "$transfer" > "$out/column/inviscid-$transfer-$n.csv"
        "$bin/dam" "$n" 120 "$transfer" water > "$out/column/water-$transfer-$n.csv"
        rows "$out/column/inviscid-$transfer-$n.csv" 122
        rows "$out/column/water-$transfer-$n.csv" 122
    done
    if ! "$bin/dam" compare "$n" "$out/column-$n.svg" > "$out/probes-$n.csv" 2> "$out/errors-$n.csv"; then
        cat "$out/errors-$n.csv" >&2
        exit 1
    fi
    rows "$out/probes-$n.csv" 113
    rows "$out/errors-$n.csv" 13
    grep -q '</svg>' "$out/column-$n.svg"
    echo "Inviscid control settings at $n cells"
    "$bin/dam" factors "$n" > "$out/factors-$n.csv"
    rows "$out/factors-$n.csv" 17
    echo "Eight paired marker seeds at $n cells"
    if ! "$bin/dam" ensemble "$n" > "$out/repeats$n.csv" 2> "$out/stats$n.csv"; then
        cat "$out/stats$n.csv" >&2
        exit 1
    fi
    rows "$out/repeats$n.csv" 17
    rows "$out/stats$n.csv" 19
done
echo "Measurements complete in $out"
