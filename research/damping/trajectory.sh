#!/bin/sh
# One row from run.sh. Never replace a finished trajectory.
set -eu
export LC_ALL=C
test "$#" -eq 4 || test "$#" -eq 8 || exit 2
bin=$1
out=$2
kind=$3
shift 3
rows=41
case "$kind" in
    balance-original|balance-column|paired-original|paired-column|modes-original|modes-column)
        test "$#" -eq 5 && test "$5" = 0
        for arg in "$1" "$2" "$4"; do
            case "$arg" in ''|*[!0-9]*) exit 2 ;; esac
        done
        case "$3" in apic|filtered) ;; *) exit 2 ;; esac
        file="$out/$kind/$1-$2-$3-$4.csv"
        if test "${kind%-*}" = paired; then driver="$bin/$kind"
        elif test "${kind#*-}" = column; then driver="$bin/column-current"
        else driver="$bin/waves"; fi
        if test "${kind%-*}" != modes; then
            rows=2
            set -- "$driver" balance "$1" "$2" "$3"
        else
            rows=5
            set -- "$driver" modes "$1" "$4" "$2" "$3"
        fi
        ;;
    base|time|space|fine)
        test "$#" -eq 1
        case "$1" in ''|*[!0-9.]*) exit 2 ;; esac
        file="$out/$kind/$1.csv"
        case "$kind" in
            base) nodes=24; intervals=768 ;;
            time) nodes=24; intervals=1536 ;;
            space) nodes=32; intervals=768 ;;
            fine) nodes=32; intervals=1536 ;;
        esac
        set -- "$bin/waves" reference "$nodes" 40 "$intervals" "$1"
        ;;
    prior|current|zero|original|seeded-current|transport-prior|transport-current|plain-prior|trace-prior|trace-current|unit-prior|unit-current|nominal-prior|nominal-current|column-current|column-prior)
        test "$#" -eq 5
        for arg in "$1" "$2" "$4" "$5"; do
            case "$arg" in ''|*[!0-9.]*) exit 2 ;; esac
        done
        case "$3" in
            apic) fraction=apic; fit=0 ;;
            filtered) fraction=1; fit=1 ;;
            *) exit 2 ;;
        esac
        file="$out/$kind/w-$1-40-$2-$3-$4-$5-gravity.csv"
        case "$kind" in
            original) set -- "$bin/waves" transfer "$1" 40 "$2" "$fraction" "$fit" "$4" "$5" gravity ;;
            seeded-current|transport-*|plain-prior|column-*) set -- "$bin/$kind" transfer "$1" 40 "$2" "$fraction" "$fit" "$4" "$5" gravity ;;
            trace-*|unit-*|nominal-*) set -- "$bin/cut-${kind#*-}" transfer "$1" 40 "$2" "$fraction" "$fit" "$4" "$5" "${kind%-*}" ;;
            *) set -- "$bin/observe" transfer "$1" 40 "$2" "$fraction" "$fit" "$4" "$5" "$kind" ;;
        esac
        ;;
    *) exit 2 ;;
esac
test ! -e "$file" && test ! -e "$file.part" || exit 2
"$@" > "$file.part"
test "$(wc -l < "$file.part")" -eq "$rows"
mv "$file.part" "$file"
echo "$file"
