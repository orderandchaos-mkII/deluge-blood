#!/bin/sh
# Reuse the archived snapshot inputs. Run quality and timing independently
# so that a reference render never competes with a timed comparison.
set -eu
export LC_ALL=C
test "$#" -eq 4 && test ! -e "$4" || { echo 'Usage: sh orbit/run.sh BIN_DIR FRAMES_DIR quality|timing|buffers NEW_DIRECTORY' >&2; exit 2; }
bin=$(CDPATH='' cd "$1" && pwd)
frames=$(CDPATH='' cd "$2" && pwd)
r=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
case "$3" in quality) lines=61 ;; timing) lines=101 ;; buffers) lines=161 ;; *) exit 2 ;; esac
(cd "$frames"; if command -v sha256sum >/dev/null; then sha256sum -c "$r/FRAMES.sha256"; else shasum -a 256 -c "$r/FRAMES.sha256"; fi)
mkdir -p "$4"
dst=$(CDPATH='' cd "$4" && pwd)
"$bin/orbit" "$3" "$frames" "$dst" > "$dst/$3.tsv"
test "$(wc -l < "$dst/$3.tsv")" -eq "$lines"
