#!/bin/sh
# Reuse the frozen run and measurement code. A new namespace file adds
# two controls to an isolated source copy, never to the library.
set -eu
export LC_ALL=C
test "$#" -eq 1 && test ! -e "$1" || { echo 'Usage: sh controls.sh NEW_DIRECTORY' >&2; exit 2; }
case "$1" in /*) dst=$1 ;; *) dst=$PWD/$1 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
stage=$(CDPATH='' cd "$scratch" && pwd)
client=$stage/research/enclosed/intervals
cd "$here"
for file in RESETS.sha256 CLIENT.sha256 RESULTS.sha256; do
    if command -v sha256sum >/dev/null; then sha256sum -c "$file"
    else shasum -a 256 -c "$file"; fi
done
mkdir -p "$client" "$stage/tools" "$stage/fluid" "$stage/research/damping"
cp "$root"/fluid/*.blood "$stage/fluid/"
cp "$root/tools/blood" "$root/tools/clang-darwin" "$stage/tools/"
cp "$root/research/damping/package.lock" "$stage/research/damping/"
if test -d "$root/.blood/pkgs"; then
    mkdir "$stage/.blood"
    ln -s "$root/.blood/pkgs" "$stage/.blood/pkgs"
fi
cp restart.blood.in "$stage/fluid/restart_experiment.blood"
cp PLAN.md PLAN.sha256 run.sh probe.blood.in "$client/"
cp CONTROL-CLIENT.sha256 "$client/CLIENT.sha256"
cd "$client"
patch -s -p1 < "$here/controls.diff"
sh run.sh "$stage/observed"
awk -F '\t' '$4=="fixed"' "$stage/observed/observations.tsv" > "$stage/new"
awk -F '\t' '$4=="fixed"' "$here/results/observations.tsv" > "$stage/old"
test "$(wc -l < "$stage/new")" -eq 96
cmp "$stage/new" "$stage/old"
mkdir -p "$dst"
cp "$stage/observed/observations.tsv" "$dst/controls.tsv"
echo 'All 96 public fixed-step observations matched.'
