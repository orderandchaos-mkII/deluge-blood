#!/bin/sh
# Share the isolated build and frozen camera setup with the orbit test.
set -eu
export LC_ALL=C
test "$#" -eq 4 && test ! -e "$4" || { echo 'Usage: sh tiles/run.sh BIN_DIR FRAMES_DIR screen|check NEW_TSV' >&2; exit 2; }
r=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
case "$3" in screen) lines=13 ;; check) lines=49 ;; *) exit 2 ;; esac
hashes() {
    if command -v sha256sum >/dev/null; then sha256sum -c "$1"; else shasum -a 256 -c "$1"; fi
}
(cd "$r"; hashes tiles/PLAN.sha256)
(cd "$2"; hashes "$r/FRAMES.sha256")
"$1/tiles" "$2" "$3" > "$4"
test "$(wc -l < "$4")" -eq "$lines"
