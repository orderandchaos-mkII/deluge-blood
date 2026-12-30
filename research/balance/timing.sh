#!/bin/sh
# Each block contains six previously published wave commands and two
# half-layer runs, one per solver. The two blocks use different transfers
# for the half layer. In the timing run every command occupies every
# position once. The shorter counter run just interchanges the two arms.
set -eu
export LC_ALL=C
usage() { echo 'Usage: sh research/balance/timing.sh DRIVERS NEW_DIRECTORY [--counters]' >&2; exit 2; }
name=times
options=-p
order=1
fields='real_s\tuser_s\tsys_s'
if test "$#" -eq 3 && test "$3" = --counters; then
    test "$(uname -s)" = Darwin || { echo 'Requires Darwin /usr/bin/time -l' >&2; exit 2; }
    name=counters
    options=-lp
    order=4
    fields='instructions\tcycles\tpeak_bytes'
elif test "$#" -ne 2; then usage; fi
bin=$(CDPATH='' cd "$1" && pwd)
for arm in baseline current; do test -x "$bin/$arm";done
mkdir "$2"
run=$(CDPATH='' cd "$2" && pwd)
mkdir "$run/outputs"
printf 'block\tround\tposition\tcommand\tarm\tcells\t%b\n' "$fields" > "$run/$name.part"
sample() {
    id=$1
    if test "$id" -lt 4; then arm=baseline; else arm=current; fi
    cells=$block
    case "$((id%4))" in
        0) command=apic; set -- transfer "$block" "$periods" 0 apic 0 ;;
        1) command=flip; set -- transfer "$block" "$periods" 0 1 0 ;;
        2) command=filtered; set -- transfer "$block" "$periods" 0 1 1 ;;
        3) command=half-$transfer; cells=16; set -- limit 8 "$transfer" mg ;;
    esac
    /usr/bin/time "$options" "$bin/$arm" "$@" > "$run/current" 2> "$run/time" ||
        { cat "$run/time" >&2; exit 1; }
    count=$((periods+1))
    if test "$cells" -eq 16; then count=11; fi
    test "$(wc -l < "$run/current")" -eq "$count"
    ref="$run/outputs/$block-$arm-$command"
    if test -f "$ref"; then cmp "$ref" "$run/current"; else cp "$run/current" "$ref"; fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t' "$block" "$round" "$pos" "$command" "$arm" "$cells" >> "$run/$name.part"
    awk -v name="$name" '
        name=="times" && $1=="real" {a=$2}
        name=="times" && $1=="user" {b=$2}
        name=="times" && $1=="sys" {c=$2}
        name=="counters" && $2=="instructions" && $3=="retired" {a=$1}
        name=="counters" && $2=="cycles" && $3=="elapsed" {b=$1}
        name=="counters" && $2=="peak" && $3=="memory" && $4=="footprint" {c=$1}
        END {if (length(a)*length(b)*length(c)==0) exit 1; print a "\t" b "\t" c}' "$run/time" >> "$run/$name.part"
}
for block in 32 48; do
    periods=4
    transfer=apic
    if test "$block" = 48; then periods=2; transfer=filtered; fi
    for round in 1 2 3 4 5 6 7 8; do
        if test "$name" = counters && test "$round" -gt 2; then break; fi
        pos=0
        for slot in 0 1 7 2 6 3 5 4; do
            pos=$((pos+1))
            sample "$(((slot+(round-1)*order)%8))"
        done
        echo "Finished block $block round $round"
    done
done
mv "$run/$name.part" "$run/$name.tsv"
for block in 32 48; do
    for command in apic flip filtered; do
        if cmp -s "$run/outputs/$block-baseline-$command" "$run/outputs/$block-current-$command"; then
            echo "$block $command wave output identical"
        else
            echo "$block $command wave output differs"
        fi
    done
done
