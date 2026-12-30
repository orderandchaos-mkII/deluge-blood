#!/bin/sh
# Time only the release. In this order each setting occupies every slot once.
set -eu
export LC_ALL=C
test "$#" -eq 3 && test -x "$1/vortex" && test -f "$2" && test ! -e "$3" || {
    echo "Usage: sh steps/time.sh PRISTINE_BIN steps-rotation.tsv NEW_TSV" >&2
    exit 2
}
test "$(cat "$1/variant")" = pristine
bin=$1/vortex
table=$2
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf 'round\tslot\tn\tseed\tdivisor\twall_seconds\tuser_seconds\tsystem_seconds\n' >"$work/log"
for round in 1 2 3 4; do
    case $round in
        1) settings="4 8 48 16" ;;
        2) settings="8 16 4 48" ;;
        3) settings="16 48 8 4" ;;
        4) settings="48 4 16 8" ;;
    esac
    slot=0
    for setting in $settings; do
        slot=$((slot+1))
        n=32
        rate=$setting
        if test "$setting" = 48; then n=48; rate=4; fi
        awk -F '\t' -v n="$n" -v div="$rate" \
            '$1==n && $2==42 && $3=="release" && $4=="volume" && $5=="unit" && $6==div' "$table" >"$work/expected"
        test "$(wc -l < "$work/expected")" -eq 4
        /usr/bin/time -p "$bin" "$n" 42 release volume unit "$rate" >"$work/actual" 2>"$work/time"
        cmp "$work/actual" "$work/expected"
        printf '%s\t%s\t%s\t42\t%s\t' "$round" "$slot" "$n" "$rate" >>"$work/log"
        awk 'NR==1 && $1=="real" { r=$2 }
             NR==2 && $1=="user" { u=$2 }
             NR==3 && $1=="sys" { s=$2 }
             END { if(NR!=3 || r<=0 || u<=0 || s=="" || s<0) exit 1; print r "\t" u "\t" s }' "$work/time" >>"$work/log"
        tail -1 "$work/log"
    done
done
cp "$work/log" "$3"
