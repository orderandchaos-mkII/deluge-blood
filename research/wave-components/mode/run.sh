#!/bin/sh
set -eu
export LC_ALL=C
test "$#" -eq 2 && test ! -e "$2" || { echo 'Usage: sh mode/run.sh BIN_DIR NEW_DIRECTORY' >&2; exit 2; }
bin=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
jobs=${JOBS:-3}
case "$jobs" in 1|2|3|4|5|6|7|8) ;; *) exit 2 ;; esac
mkdir -p "$2"
dst=$(CDPATH='' cd "$2" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
dir=$(CDPATH='' cd "$stage" && pwd)
export bin dir
test "$(wc -l < "$here/cases")" -eq 192
xargs -P "$jobs" -n 6 /bin/sh -c '
    set -eu
    file=$dir/$1-$2-$3-$4-$5-$6
    "$bin/wave" "$@" > "$file"
    test "$(wc -l < "$file")" -eq 192
' _ < "$here/cases"
cp "$here/../../vortex/waves/header" "$dir/signals"
tr ' ' '-' < "$here/cases" > "$dir/order"
while IFS= read -r key; do cat "$dir/$key" >> "$dir/signals"; done < "$dir/order"
test "$(wc -l < "$dir/signals")" -eq 36865
gzip -n -9 -c "$dir/signals" > "$dst/observations.tsv.gz"
echo '576 trajectories complete'
