#!/bin/sh
# All baseline trajectories in the instrumented build must agree with
# public Solver.step compiled against the pristine release.
set -eu
export LC_ALL=C
test "$#" -eq 2 && test -d "$1" && test -d "$2" || {
    echo 'Usage: sh research/vortex/compare.sh ALL_RESULTS PRISTINE_RESULTS' >&2; exit 2
}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for group in development reserved cube paths waves; do
    case "$group" in
        development) lines=69 ;;
        reserved) lines=241 ;;
        cube) lines=49 ;;
        paths) lines=145 ;;
        waves) lines=6913 ;;
    esac
    awk -F '\t' -v group="$group" 'NR==1 ||
        (group=="waves" && $5=="release") ||
        ((group=="paths" || group=="cube") && $3=="release") ||
        ((group=="development" || group=="reserved") && $3=="release" && $4=="volume")
    ' "$1/$group.tsv" > "$work/base"
    test "$(wc -l < "$work/base")" -eq "$lines"
    cmp "$work/base" "$2/$group.tsv"
    echo "$group matches the unmodified library"
done
