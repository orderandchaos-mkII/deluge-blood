#!/bin/sh
# Run the manifest in parallel, then assemble in design order.
set -eu
export LC_ALL=C
test "$#" -eq 3 || test "$#" -eq 4 || exit 2
group=$1
test -f "$2" && test -x "$2" || exit 2
workers=${4:-1}
case "$workers" in 0*|''|*[!0-9]*) exit 2;; esac
case "$group" in
    matrix) expected=180 ;;
    placement) expected=98 ;;
    response) expected=1176 ;;
    reversal) expected=102 ;;
    transfer) expected=228 ;;
    refine) expected=864 ;;
    *) exit 2 ;;
esac
mkdir "$3"
cp "$2" "$3/solver"
cd "$3"
seeds="0 42 7019 19087 63443 290113 611019 1104073 2132051"
case "$group" in transfer|refine) seeds="0 3102803 4017089 6079139 7012991" ;; esac
for seed in $seeds;do
    if test "$group" = response || test "$group" = reversal || test "$group" = refine;then
        layouts='plain fit4 half fit1 fit16 fit64'
        if test "$group" != response;then layouts='plain fit4';fi
        if test "$seed" = 0;then layouts=lattice;fi
        for amp in 5 15;do
            for force in gravity capillary both;do
                for scheme in $layouts;do
                    job="$group $seed $scheme $force $amp"
                    if test "$group" = refine;then
                        for n in 16 24;do
                            for r in 1 2;do echo "$job $n $r";done
                        done
                    else
                        echo "$job"
                    fi
                done
            done
        done
    else
        echo "$group $seed"
    fi
done > jobs
xargs -L 1 -P "$workers" sh -c '
    set -eu
    id=$(printf "%s\n" "$*" | tr " " "-")
    ./solver "$@" > "$id.tsv"
    case "$1" in
        matrix) lines=21 ;;
        response|refine) lines=5 ;;
        transfer) if test "$2" = 0;then lines=37;else lines=49;fi ;;
        reversal) lines=2 ;;
        placement) if test "$2" = 0;then lines=3;else lines=13;fi ;;
    esac
    test "$(wc -l < "$id.tsv")" -eq "$lines"
' sh < jobs
while IFS= read -r job;do
    file="$(printf '%s\n' "$job" |tr ' ' '-').tsv"
    if test ! -s header;then head -1 "$file" > header;cat header;fi
    head -1 "$file" |cmp - header
    tail -n +2 "$file"
done < jobs > rows
test "$(wc -l < rows)" -eq "$((expected+1))"
mv rows "$group.tsv"
