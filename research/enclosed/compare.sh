#!/bin/sh
set -eu
export LC_ALL=C
test "$#" -eq 1 || exit 2
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
frozen=$here/../vortex/results/observations
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
gzip -cd "$frozen/reserved.tsv.gz" > "$stage/all"
awk 'NR==1 || ($3=="history" && $4=="laplace")' "$stage/all" > "$stage/reserved.tsv"
awk 'NR==1 || $3=="history"' "$frozen/cube.tsv" > "$stage/cube.tsv"
test "$(wc -l < "$stage/reserved.tsv")" -eq 241
test "$(wc -l < "$stage/cube.tsv")" -eq 25
cmp "$frozen/reference.tsv" "$1/reference.tsv"
cmp "$stage/reserved.tsv" "$1/reserved.tsv"
cmp "$stage/cube.tsv" "$1/cube.tsv"
echo 'All 264 observations and the numerical reference match the stored trial.'
