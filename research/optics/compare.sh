#!/bin/sh
# Score all six settings against independent 128-sample references on
# the exact same marker arrays. Keep uncompressed linear RGB for cmp.
set -eu
export LC_ALL=C
test "$#" -eq 3 && test ! -e "$3" || { echo 'Usage: sh compare.sh BIN_DIR FRAMES_DIR NEW_RESULTS' >&2; exit 2; }
bin=$1
frames=$2
out=$3
mkdir -p "$out/baseline" "$out/current"
for w in 240 640; do
    for k in 1 3 5 0 2 4; do
        for shot in break twist; do
            name="$shot-$k-$w"
            for mode in preview standard final target check; do
                "$bin/before" "$frames" "$out/baseline" "$shot" "$k" "$w" "$mode" 1 >> "$out/reference.log"
            done
            for mode in preview fast standard final fine detail; do
                "$bin/shutter" "$frames" "$out/current" "$shot" "$k" "$w" "$mode" 1 >> "$out/candidate.log"
                case "$mode" in
                    preview|standard|final)
                        for ext in pfm png; do
                            cmp "$out/baseline/$name-$mode.$ext" "$out/current/$name-$mode.$ext"
                        done ;;
                esac
            done
        done
    done
    "$bin/measure" "$out/baseline" "$out/current" "$w" 1 preview fast standard final fine detail > "$out/quality-$w.tsv"
    test "$(wc -l < "$out/quality-$w.tsv")" -eq 85
done
"$bin/measure" references "$out/baseline" "$out/current" > "$out/references.tsv"
test "$(wc -l < "$out/references.tsv")" -eq 7
