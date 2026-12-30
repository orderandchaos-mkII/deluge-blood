#!/bin/sh
# Single-frame runs include input, both image formats and disk output.
set -eu
export LC_ALL=C
test "$#" -eq 4 && test ! -e "$4" || { echo 'Usage: sh stills.sh BIN_DIR FRAMES_DIR references|timing NEW_DIRECTORY' >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
bin=$(CDPATH='' cd "$1" && pwd)
frames=$(CDPATH='' cd "$2" && pwd)
hashes() {
    if command -v sha256sum >/dev/null; then sha256sum -c "$1"; else shasum -a 256 -c "$1"; fi
}
(cd "$here"; hashes STILLS.sha256)
(cd "$frames"; hashes "$here/FRAMES.sha256")
out=$4
if test "$3" = references; then
    mkdir -p "$out"
    for shot in break twist; do
        for mode in target check; do
            "$bin/before" "$frames" "$out" "$shot" 3 1920 "$mode" 1 >> "$out/renders.tsv"
            echo "$shot $mode" >&2
        done
    done
    test "$(wc -l < "$out/renders.tsv")" -eq 4
    exit
fi
test "$3" = timing && test "$(uname -s)" = Darwin || exit 2
mkdir -p "$out/up" "$out/down"
printf 'order\tscene\tframe\twidth\tsetting\tworkers\tseconds\tmax_rss_bytes\tcrc_pfm\tcrc_png\n' > "$out/stills.tsv"
for order in up down; do
    if test "$order" = up; then
        shots='break twist'
        modes='preview fast standard final fine detail'
    else
        shots='twist break'
        modes='detail fine final standard fast preview'
    fi
    for shot in $shots; do
        for mode in $modes; do
            /usr/bin/time -l "$bin/shutter" "$frames" "$out/$order" "$shot" 3 1920 "$mode" 1 > "$out/row" 2> "$out/clock" || { cat "$out/clock"; exit 1; }
            seconds=$(awk '$2 == "real" {print $1}' "$out/clock")
            rss=$(awk '/maximum resident set size/ {print $1}' "$out/clock")
            test -n "$seconds" && test "$rss" -gt 0
            awk -v a="$order" -v t="$seconds" -v m="$rss" 'BEGIN { OFS="\t" } { print a,$1,$2,$3,$4,$6,t,m,$14,$15 }' "$out/row" >> "$out/stills.tsv"
            if test "$order" = down; then
                for ext in png pfm; do
                    name="$shot-3-1920-$mode.$ext"
                    cmp "$out/up/$name" "$out/down/$name"
                done
            fi
            echo "$order $shot $mode" >&2
        done
    done
done
test "$(wc -l < "$out/stills.tsv")" -eq 25
