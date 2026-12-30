#!/bin/sh
# End-to-end process measurements including identical diagnostic samples.
# Use one binary, alternate the order, and compare every output to its
# saved trajectory before retaining a timing.
set -eu
export LC_ALL=C
test "$#" -eq 3 || { echo "Usage: sh timing.sh RUNNER DEVELOPMENT.tsv NEW_LOG" >&2; exit 2; }
binary=$1
table=$2
dest=$3
test -x "$binary" && test -f "$table" && test ! -e "$dest" || exit 2
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf 'cells\tseed\tpair\torder\tmethod\tdomain\twall_seconds\tuser_seconds\tsystem_seconds\n' > "$work/log"
for n in 32 48; do
    for seed in 0 93871; do
        for pair in 1 2 3 4; do
            case "$seed-$pair" in
                0-1|0-4|93871-2|93871-3) order="release history" ;;
                *) order="history release" ;;
            esac
            slot=0
            for method in $order; do
                slot=$((slot+1))
                domain=volume
                if test "$method" = history; then domain=laplace; fi
                awk -F '\t' -v n="$n" -v seed="$seed" -v mode="$method" -v dom="$domain" \
                    '$1==n && $2==seed && $3==mode && $4==dom && $5=="unit" && $6==4' "$table" > "$work/expected"
                test "$(wc -l < "$work/expected")" -eq 4
                /usr/bin/time -p "$binary" "$n" "$seed" "$method" "$domain" unit 4 > "$work/actual" 2> "$work/time"
                cmp "$work/expected" "$work/actual"
                printf '%s\t%s\t%s\t%s\t%s\t%s\t' "$n" "$seed" "$pair" "$slot" "$method" "$domain" >> "$work/log"
                awk 'NR==1 && $1=="real" { r=$2 }
                     NR==2 && $1=="user" { u=$2 }
                     NR==3 && $1=="sys" { s=$2 }
                     END { if(NR!=3 || r<=0 || u<=0 || s=="" || s<0) exit 1; print r "\t" u "\t" s }' "$work/time" >> "$work/log"
                tail -1 "$work/log"
            done
        done
    done
done
cp "$work/log" "$dest"
