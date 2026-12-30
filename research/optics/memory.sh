#!/bin/sh
# Darwin time -l. Record the process maximum resident size in bytes.
set -eu
export LC_ALL=C
test "$#" -eq 3 && test ! -e "$3" || { echo 'Usage: sh memory.sh BIN_DIR FRAMES_DIR NEW_DIRECTORY' >&2; exit 2; }
test "$(uname -s)" = Darwin || exit 2
bin=$1
frames=$2
out=$3
mkdir -p "$out/before" "$out/shutter"
printf 'build\tscene\tframe\twidth\tsetting\tmax_rss_bytes\tcrc_pfm\tcrc_png\n' > "$out/memory.tsv"
for shot in break twist; do
    if test "$shot" = break; then sequence='before shutter'; else sequence='shutter before'; fi
    for mode in preview standard final; do
        for build in $sequence; do
            /usr/bin/time -l "$bin/$build" "$frames" "$out/$build" "$shot" 3 1920 "$mode" 1 > "$out/row" 2> "$out/time" || { cat "$out/time"; exit 1; }
            rss=$(awk '/maximum resident set size/ {print $1}' "$out/time")
            test "$rss" -gt 0
            awk -v name="$build" -v bytes="$rss" 'BEGIN { OFS="\t" } {print name,$1,$2,$3,$4,bytes,$14,$15}' "$out/row" >> "$out/memory.tsv"
        done
        for ext in png pfm; do
            name="$shot-3-1920-$mode.$ext"
            cmp "$out/before/$name" "$out/shutter/$name"
        done
    done
done
test "$(wc -l < "$out/memory.tsv")" -eq 13
