#!/bin/sh
# Run the two solvers and the three rejected alternatives from clean builds.
set -eu
export LC_ALL=C
test "$#" -eq 2 || test "$#" -eq 3 || {
    echo 'Usage: sh research/balance/replay.sh DRIVERS NEW_DIRECTORY [WORKERS]' >&2
    exit 2
}
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
bin=$(CDPATH='' cd "$1" && pwd)
workers=${3:-1}
case "$workers" in ''|0*|*[!0-9]*) exit 2 ;; esac
for variant in baseline current threshold absolute volume; do
    test -f "$bin/$variant" && test -x "$bin/$variant"
done
mkdir "$2"
root=$(CDPATH='' cd "$2" && pwd)
mkdir "$root/jobs" "$root/raw"
measure() {
    id=$1-$2
    echo "Running $id"
    sh "$here/run.sh" "$2" "$bin/$1" "$root/jobs/$id" "$workers" > "$root/jobs/$id.log"
    cp "$root/jobs/$id/$2.tsv" "$root/raw/$id.tsv"
}
measure baseline mixref
measure threshold sweep
measure absolute shelf
measure volume partial
for group in sweep scale shelf limit partial rest turn mix double held; do
    measure baseline "$group"
    measure current "$group"
done
echo "Complete $root/raw"
