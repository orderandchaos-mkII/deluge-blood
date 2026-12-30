#!/bin/sh
# Render identical marker files on two native toolchains. Check each one's
# released recipes against the current code before comparing compilers.
set -eu
export LC_ALL=C BLOOD_THREADS=3
test "$#" -eq 4 && test ! -e "$4" || { echo 'Usage: sh run.sh BIN_22 BIN_26 FRAMES NEW_OUTPUT' >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
frames=$(CDPATH='' cd "$3" && pwd)
if command -v sha256sum >/dev/null; then
    (cd "$frames" && sha256sum -c "$here/../FRAMES.sha256")
else
    (cd "$frames" && shasum -a 256 -c "$here/../FRAMES.sha256")
fi
mkdir -p "$4/before"
for bin in "$1" "$2"; do
    if test "$bin" = "$1"; then dir=$4/first; else dir=$4/second; fi
    mkdir "$dir"
    for width in 640 240; do
        for k in 1 3 5; do
            for shot in break twist; do
                for mode in preview fast standard final fine detail; do
                    case "$mode" in
                        fast) old=f-2 ;; fine) old=d-8 ;; detail) old=d-6 ;; *) old=$mode ;;
                    esac
                    "$bin/before" "$frames" "$4/before" "$shot" "$k" "$width" "$old" 1 >> "$dir/before.log"
                    "$bin/shutter" "$frames" "$dir" "$shot" "$k" "$width" "$mode" 1 >> "$dir/current.log"
                    key=$shot-$k-$width
                    for ext in pfm png; do
                        cmp "$4/before/$key-$old.$ext" "$dir/$key-$mode.$ext"
                    done
                done
            done
        done
    done
done
"$1/versions" "$4/first" "$4/second" > "$4/compilers.tsv"
"$2/versions" "$4/first" "$4/second" > "$4/other.tsv"
cmp "$4/compilers.tsv" "$4/other.tsv"
test "$(wc -l < "$4/compilers.tsv")" -eq 73
