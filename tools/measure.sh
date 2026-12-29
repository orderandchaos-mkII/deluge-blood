#!/bin/sh
# Recreate the numerical data in the release using the current checkout.
# All simulations, statistics and plots are produced by the Blood programs.
set -eu
scope=${2-full}
usage() {
    echo 'Usage: tools/measure.sh NEW_DIRECTORY [full|surface|stability|transfer|accuracy]' >&2
    exit 2
}
if [ "$#" -gt 2 ] || [ -z "${1-}" ]; then usage; fi
case "$scope" in full|surface|stability|transfer|accuracy) ;; *) usage ;; esac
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
if [ "$scope" = accuracy ]; then set -- waves; fi
if [ "$scope" = transfer ]; then set -- waves dam; fi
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

# Keep the dimensions fixed when changing resolution. One CSV per run
# also makes it possible to repeat a single comparison on a different CPU.
wave_run() {
    file=$1
    shift
    "$bin/waves" transfer "$@" > "$dest/$file.csv"
    rows "$dest/$file.csv" "$(($2 + 1))"
}

wave_group() {
    # prefix, length in cells, periods, placement, step divisor, A/L, force
    wave_run "$1-apic-$4" "$2" "$3" "$4" apic 0 "$5" "$6" "$7"
    wave_run "$1-flip-$4" "$2" "$3" "$4" 0.98 0 "$5" "$6" "$7"
    wave_run "$1-filtered-$4" "$2" "$3" "$4" 1 1 "$5" "$6" "$7"
}

# Match the channel, reference and square-tank files in the v1.2.1
# measurement archive. The reference reuses only the measurement code.
if [ "$scope" = accuracy ] || [ "$scope" = full ]; then
    base=$out
    if [ "$scope" = full ]; then base=$out/accuracy; mkdir "$base"; fi
    dest=$base/updated
    mkdir "$dest" "$base/reference"
    echo 'Nonlinear standing waves, spatial and temporal refinement'
    for amp in 0.0001 0.005 0.01 0.015 0.02 0.025 0.03; do
        for nodes in 8 12 16 24 32; do
            intervals=384
            if [ "$nodes" -eq 24 ]; then intervals='96 192 384 768'; fi
            for steps in $intervals; do
                file=$base/reference/r-$nodes-$steps-$amp.csv
                "$bin/waves" reference "$nodes" 100 "$steps" "$amp" > "$file"
                rows "$file" 101
            done
        done
    done
    for method in apic filtered; do
        if [ "$method" = apic ]; then set -- apic 0; else set -- 1 1; fi
        echo "Still water and small waves, $method"
        for seed in 0 93871 519 3307 27331 88807 424081; do
            file=$dest/q-32-$seed-$method.csv
            "$bin/waves" balance 32 "$seed" "$method" > "$file"
            rows "$file" 2
            wave_run "small-$method-$seed" 32 40 "$seed" "$@" 192 0.005 gravity
        done
        echo "Reserved layouts, $method"
        for n in 32 48; do
            seeds='271828 314159 57721 141421 161803 173205'
            amplitudes='0.015 0.025'
            if [ "$n" -eq 48 ]; then seeds='223607 244949'; amplitudes=0.015; fi
            for seed in $seeds; do
                file=$dest/q-$n-$seed-$method.csv
                "$bin/waves" balance "$n" "$seed" "$method" > "$file"
                rows "$file" 2
                for amp in $amplitudes; do
                    wave_run "w-$n-40-$seed-$method-192-$amp-gravity" "$n" 40 "$seed" "$@" 192 "$amp" gravity
                done
            done
        done
        echo "Square tanks, $method"
        for n in 16 32; do
            for depth in 1 2 3; do
                for seed in 0 6791; do
                    file=$dest/mode-$n-$depth-$seed-$method.csv
                    "$bin/waves" modes "$n" "$depth" "$seed" "$method" > "$file"
                    rows "$file" 5
                done
            done
        done
    done
    if [ "$scope" = accuracy ]; then
        echo "Accuracy measurements complete in $out"
        exit 0
    fi
fi

if [ "$scope" = transfer ] || [ "$scope" = full ]; then
    dest="$out"
    if [ "$scope" = full ]; then dest="$out/transfers"; mkdir "$dest"; fi
    mkdir "$dest/checks"
    for n in 32 48 64; do
        echo "Fixed-width gravity waves, $n cells, 100 periods"
        for seed in 0 93871; do
            wave_group "gravity-$n" "$n" 100 "$seed" 192 0.02 gravity
        done
    done
    echo 'Transfer controls at 32 cells'
    for seed in 0 93871; do
        wave_run "checks/pure-$seed" 32 40 "$seed" 1 0
        wave_run "checks/half-$seed" 32 40 "$seed" 1 0.5
        wave_run "checks/blended-$seed" 32 40 "$seed" 0.98 1
    done
    for seed in 519 3307 27331 88807 424081; do
        wave_group checks/seed 32 40 "$seed" 192 0.02 gravity
    done
    for steps in 96 384; do
        wave_group "checks/steps-$steps" 32 40 0 "$steps" 0.02 gravity
    done
    for amp in 0.01 0.03; do
        wave_group "checks/height-$amp" 32 40 0 192 "$amp" gravity
    done
    for n in 16 32 48 64; do
        periods=16
        if [ "$n" = 64 ]; then periods=8; fi
        echo "Fixed-width capillary waves, $n cells"
        wave_group "capillary-$n" "$n" "$periods" 0 192 0.02 capillary
    done
    wave_group combined-32 32 16 0 192 0.02 combined
    # Isolate the PIC blend on capillary waves. Unfiltered pure FLIP
    # can grow strong local currents before the wave itself visibly fades.
    for n in 32 48; do
        wave_run "checks/capillary-$n-pure-0" "$n" 3 0 1 0 192 0.02 capillary
        wave_run "checks/capillary-$n-blended-0" "$n" 16 0 0.98 1 192 0.02 capillary
        wave_run "checks/capillary-$n-blend99-0" "$n" 16 0 0.99 1 192 0.02 capillary
    done
    for n in 12 24 48; do
        echo "Filtered water column at $n cells in both tanks"
        "$bin/dam" filtered "$n" > "$dest/filtered-$n.csv"
        rows "$dest/filtered-$n.csv" 3
    done
    if [ "$scope" = transfer ]; then
        echo "Transfer measurements complete in $out"
        exit 0
    fi
fi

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
