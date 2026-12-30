#!/bin/sh
# Reuse the original client on three temporary builds. Check both the
# public inputs and the files after patching before running any solver.
set -eu
export LC_ALL=C
test "$#" -eq 1 && test ! -e "$1" || { echo 'Usage: sh ratio.sh NEW_DIRECTORY' >&2; exit 2; }
mkdir -p "$1"
dst=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
work=$(CDPATH='' cd "$scratch" && pwd)
verify() {
    if command -v sha256sum >/dev/null; then sha256sum -c "$1"
    else shasum -a 256 -c "$1"; fi
}
cd "$here"
for file in TRIAL.sha256 RATIOS.sha256 PLAN.sha256 CLIENT.sha256 RESULTS.sha256 CONTROL-RESULTS.sha256; do verify "$file"; done
for arm in trial3 public5 trial5; do
    stage=$work/$arm
    client=$stage/research/enclosed/intervals
    mkdir -p "$client" "$stage/tools" "$stage/fluid" "$stage/research/damping"
    cp "$root"/fluid/*.blood "$stage/fluid/"
    cp "$root/tools/blood" "$root/tools/clang-darwin" "$stage/tools/"
    cp "$root/research/damping/package.lock" "$stage/research/damping/"
    if test -d "$root/.blood/pkgs"; then
        mkdir "$stage/.blood"
        ln -s "$root/.blood/pkgs" "$stage/.blood/pkgs"
    fi
    cp run.sh probe.blood.in "$client/"
    case "$arm" in trial*) (cd "$stage" && patch -s -p1 < "$here/ratio.diff");; esac
    case "$arm" in *5) (cd "$client" && patch -s -p1 < "$here/mild.diff");; esac
    # Supply the frozen runner with this arm's expected solver and client.
    awk -v a="$arm" '$2==a"/fluid/enclosed.blood"{print $1 "  ../../../fluid/enclosed.blood"}' RATIO-BUILDS.sha256 > "$client/PLAN.sha256"
    awk -v a="$arm" '$2==a"/research/enclosed/intervals/probe.blood.in"{print $1 "  probe.blood.in"}' RATIO-BUILDS.sha256 > "$client/CLIENT.sha256"
    grep '  run.sh$' CLIENT.sha256 >> "$client/CLIENT.sha256"
done
(cd "$work" && verify "$here/RATIO-BUILDS.sha256")
awk -F '\t' '$4=="fixed"' results/observations.tsv > "$work/fixed"
test "$(wc -l < "$work/fixed")" -eq 96
for arm in trial3 public5 trial5; do
    echo "Starting $arm"
    stage=$work/$arm
    sh "$stage/research/enclosed/intervals/run.sh" "$stage/observed"
    awk -F '\t' '$4=="fixed"' "$stage/observed/observations.tsv" > "$work/new"
    cmp "$work/new" "$work/fixed"
    cp "$stage/observed/observations.tsv" "$dst/$arm.tsv"
done
echo 'All 96 fixed observations matched in all three arms.'
