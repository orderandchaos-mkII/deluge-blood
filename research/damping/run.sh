#!/bin/sh
# From the project root. Keep every input and all intermediate files together.
set -eu
export LC_ALL=C
case "${1:-}" in
    full|sample) ;;
    *) echo "Usage: sh research/damping/run.sh full|sample NEW_DIRECTORY [JOBS]" >&2; exit 2 ;;
esac
test "$#" -eq 2 || test "$#" -eq 3 || exit 2
jobs=${3:-1}
case "$jobs" in ''|0*|*[!0-9]*) echo "Use a positive worker count" >&2; exit 2 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
mkdir "$2"
run=$(CDPATH='' cd "$2" && pwd)
mkdir "$run/workers" "$run/data"
cp "$here/trajectory.sh" "$run/workers/"
if test "$1" = full; then
    cat "$here/cases.txt" "$here/height.txt" "$here/reserved.txt" > "$run/cases.txt"
else
    grep '^scan 32 1299709 apic 192 0\.015 1$' "$here/cases.txt" > "$run/cases.txt"
fi
awk '!seen[$6]++ { print "base",$6; print "space",$6; print "time",$6; print "fine",$6 }' "$run/cases.txt" > "$run/references"
awk -v plan="$1" 'NF != 7 || seen[$2,$3,$4,$5,$6]++ { exit 1 }
    {
        key = $2 " " $3 " " $4 " " $5 " " $6
        print "original",key
        if ($1 == "reserved") {
            print "column-current",key
            next
        }
        if ($1 == "height" || $1 == "lattice") {
            print "column-prior",key
            print "column-current",key
        }
        if ($1 == "height") {
            print "plain-prior",key
            print "trace-prior",key
            print "trace-current",key
            print "nominal-prior",key
            print "nominal-current",key
            print "unit-prior",key
            print "unit-current",key
            next
        }
        print "prior",key
        print "current",key
        if ($7) print "zero",key
        a = int(100*$2*$6+0.5)
        if (($1 == "scan" || $1 == "lattice") && (a == 48 || a == 72)) {
            print "transport-prior",key
            print "transport-current",key
            if (plan == "full" && $2 == 32) print "seeded-current",key
        }
    }' "$run/cases.txt" > "$run/jobs"
if test "$1" = full; then
    for method in apic filtered; do
        for grid in 32 48; do
            for seed in 0 49979687 67867967 86028121 104395301; do
                for arm in original column; do
                    echo "balance-$arm $grid $seed $method 0 0"
                    echo "paired-$arm $grid $seed $method 0 0"
                done
            done
        done
        for grid in 16 32; do
            for depth in 1 2 3; do
                for seed in 0 6791; do
                    for arm in original column; do
                        echo "modes-$arm $grid $seed $method $depth 0"
                    done
                done
            done
        done
    done >> "$run/jobs"
    test "$(wc -l < "$run/jobs")" -eq 900 && test "$(wc -l < "$run/references")" -eq 48 || exit 1
else
    test "$(wc -l < "$run/jobs")" -eq 6 && test "$(wc -l < "$run/references")" -eq 4 || exit 1
fi
# Use the actual job lists so a new experimental arm always has a destination.
awk '!seen[$1]++ { print $1 }' "$run/references" "$run/jobs" |
    while IFS= read -r kind; do mkdir "$run/data/$kind"; done
sh "$here/build.sh" "$run/bin"
xargs -P "$jobs" -n 2 sh "$run/workers/trajectory.sh" "$run/bin" "$run/data" < "$run/references"
xargs -P "$jobs" -n 6 sh "$run/workers/trajectory.sh" "$run/bin" "$run/data" < "$run/jobs"
if test "$1" = full; then
    "$run/bin/static" noise > "$run/data/static.part"
    test "$(wc -l < "$run/data/static.part")" -eq 1537
    mv "$run/data/static.part" "$run/data/static.tsv"
    "$run/bin/static" paired > "$run/data/paired.part"
    test "$(wc -l < "$run/data/paired.part")" -eq 1537
    mv "$run/data/paired.part" "$run/data/paired.tsv"
fi
sh "$here/report.sh" "$run" "$run/report"
