#!/bin/sh
set -eu
export LC_ALL=C
test "$#" -eq 4 && test ! -e "$4" || { echo 'Usage: sh calibrate.sh BIN_DIR FRAMES_DIR REFERENCE_DIR NEW_OUTPUT' >&2; exit 2; }
bin=$1
frames=$2
ref=$3
dst=$4
mkdir -p "$dst"
modes='preview standard final f-1 f-2 f-3 f-4 f-5 f-6 f-7 f-8 d-1 d-2 d-3 d-4 d-5 d-6 d-7 d-8'
for shot in break twist; do
    for k in 0 2 4; do
        for m in $modes; do
            "$bin/before" "$frames" "$dst" "$shot" "$k" 240 "$m" 1 >> "$dst/log"
        done
    done
done
"$bin/measure" "$ref" "$dst" 240 2 $modes > "$dst/development.tsv"
