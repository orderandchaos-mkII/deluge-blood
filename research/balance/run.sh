#!/bin/sh
# sh research/balance/run.sh GROUP DRIVER NEW_DIRECTORY [WORKERS]
set -eu
export LC_ALL=C
test "$#" -eq 3 || test "$#" -eq 4 || exit 2
test -f "$2" && test -x "$2" || exit 2
workers=${4:-1}
case "$workers" in ''|0*|*[!0-9]*) exit 2 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
case "$1" in
    rest) expected=96 ;;
    turn) expected=84 ;;
    mixref) expected=4 ;;
    mix) expected=112 ;;
    double) expected=48 ;;
    sweep) expected=24 ;;
    scale) expected=72 ;;
    limit) expected=12 ;;
    partial) expected=32 ;;
    shelf) expected=12 ;;
    held) expected=32 ;;
    *) exit 2 ;;
esac
mkdir "$3"
run=$(CDPATH='' cd "$3" && pwd)
mkdir "$run/data"
cp "$2" "$run/driver"
cp "$here/worker.sh" "$run/worker.sh"
sh "$here/jobs.sh" "$1" > "$run/jobs"
test "$(wc -l < "$run/jobs")" -eq "$expected"
awk 'seen[$0]++ { exit 1 }' "$run/jobs"
xargs -L 1 -P "$workers" sh "$run/worker.sh" "$run" < "$run/jobs"
# Keep the manifest order independent of the order jobs completed in.
while IFS= read -r row; do
    file="$run/data/$(printf '%s\n' "$row" | tr ' ' '-').tsv"
    test -s "$file"
    if test ! -f "$run/header"; then
        head -n 1 "$file" > "$run/header"
        cat "$run/header"
    else
        head -n 1 "$file" | cmp - "$run/header"
    fi
    tail -n +2 "$file"
done < "$run/jobs" > "$run/$1.tsv.part"
mv "$run/$1.tsv.part" "$run/$1.tsv"
echo "Complete $run/$1.tsv"
