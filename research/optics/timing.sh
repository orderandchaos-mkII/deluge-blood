#!/bin/sh
# Run after generating the exact marker files. One complete cycle in
# each order at each of three stages of motion per camera.
set -eu
export LC_ALL=C
test "$#" -eq 3 || { echo 'Usage: sh timing.sh BIN_DIR FRAMES_DIR NEW_RESULT' >&2; exit 2; }
bin=$1
frames=$2
out=$3
test ! -e "$out" && test -x "$bin/before" && test -x "$bin/shutter" || exit 2
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
header='order build scene frame width setting rep workers markers voxels prepare_ns camera_ns develop_ns png_ns total_ns crc_pfm crc_png'
printf '%s\n' "$header" | tr ' ' '\t' > "$stage/result"
for k in 1 3 5; do
    for order in up down; do
        if test "$order" = up; then
            shots='break twist'
            jobs='before-preview shutter-preview shutter-fast before-standard shutter-standard before-final shutter-final shutter-fine shutter-detail'
        else
            shots='twist break'
            jobs='shutter-detail shutter-fine shutter-final before-final shutter-standard before-standard shutter-fast shutter-preview before-preview'
        fi
        for s in $shots; do
            for job in $jobs; do
                build=${job%-*}
                mode=${job#*-}
                "$bin/$build" "$frames" - "$s" "$k" 640 "$mode" 4 > "$stage/log"
                test "$(wc -l < "$stage/log")" -eq 4
                # The first capture has no refresh. The second grows the
                # surface buffers. Use rows 2 and 3 for the steady timings.
                cut -f 1-4,6-8,14-15 "$stage/log" | sort -u > "$stage/key"
                test "$(wc -l < "$stage/key")" -eq 1
                case "$mode" in
                    preview|standard|final)
                        key="$stage/$s-$k-$mode"
                        if test -f "$key"; then cmp "$key" "$stage/key"; else cp "$stage/key" "$key"; fi ;;
                esac
                awk -v b="$build" -v a="$order" 'BEGIN { OFS="\t" } { print a,b,$0 }' "$stage/log" >> "$stage/result"
            done
            echo "$s $k $order complete" >&2
        done
    done
done
test "$(wc -l < "$stage/result")" -eq 433
cp "$stage/result" "$out"
