#!/bin/sh
# Full replay. Only logs, manifests and raw data survive the run.
set -eu
export LC_ALL=C
usage() {
    echo 'Usage: sh research/water/replay.sh NEW_DIRECTORY [WORKERS]' >&2
    exit 2
}
test "$#" -eq 1 || test "$#" -eq 2 || usage
workers=${2:-1}
case "$workers" in ''|0*|*[!0-9]*) usage ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
mkdir "$1"
root=$(CDPATH='' cd "$1" && pwd)
mkdir "$root/raw" "$root/log"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
measure() {
    variant=$1
    study=$2
    name=$3
    echo "Measuring $name"
    sh "$here/measure.sh" "$study" "$scratch/$variant" "$scratch/job-$name" "$workers"
    cp "$scratch/job-$name/jobs" "$root/log/$name.jobs"
    cp "$scratch/job-$name/$study.tsv" "$root/raw/$name.tsv"
}
for arm in base no-jump no-limit no-shift; do
    echo "Building $arm"
    sh "$here/build.sh" "$arm" "$scratch/$arm" > "$root/log/$arm.build" 2>&1 || {
        cat "$root/log/$arm.build" >&2
        exit 1
    }
    measure "$arm" matrix "$arm"
done
for group in placement transfer response reversal refine; do
    measure base "$group" "$group"
done
for scale in base inner local modes; do
    echo "Measuring impulse-$scale"
    sh "$here/impulse/run.sh" "$scratch/impulse-$scale" "$scale" > "$root/log/impulse-$scale.build" 2>&1 || {
        cat "$root/log/impulse-$scale.build" >&2
        exit 1
    }
    cp "$scratch/impulse-$scale/impulse.tsv" "$root/raw/impulse-$scale.tsv"
done
echo "Observations written to $root/raw"
