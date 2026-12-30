#!/bin/sh
# Diagnostic experiment. Only patch a temporary copy of v1.2.3.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -ge 1 && test "$#" -le 2 && test ! -e "$1" || { echo 'Usage: sh research/wave-components/build.sh NEW_DIRECTORY [mode]' >&2; exit 2; }
if test "$#" -eq 2 && test "$2" != mode; then exit 2; fi
case "$1" in /*) dst=$1 ;; *) dst=$PWD/$1 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
src=$here/../vortex
cd "$here/../.."
sh "$src/inputs.sh" > /dev/null
(cd "$here"; if command -v sha256sum >/dev/null; then sha256sum -c PLAN.sha256; else shasum -a 256 -c PLAN.sha256; fi)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
stage=$(CDPATH='' cd "$scratch" && pwd)
sh "$src/source.sh" "$stage"
cp "$stage/research/damping/package.lock" "$stage/package.lock"
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' "$stage/package.lock")
test -n "$digest"
if test -d ".blood/pkgs/$digest"; then
    mkdir -p "$stage/.blood/pkgs"
    cp -R ".blood/pkgs/$digest" "$stage/.blood/pkgs/"
fi
cd "$stage"
mkdir challenge
printf '%s\n' 'Workspace { members: ["fluid","challenge"] }' > workspace.blood
cp "$src"/waves/*.blood challenge/
cp "$src"/trial.blood "$src"/support.blood "$src"/spline.blood "$src"/vortex_tests.blood fluid/
patch -s -p1 < "$src/probes.diff"
patch -s -p1 < "$here/components.diff"
if test "$#" -eq 2; then
    (cd "$here/mode"; if command -v sha256sum >/dev/null; then sha256sum -c PLAN.sha256; else shasum -a 256 -c PLAN.sha256; fi)
    patch -s -p1 < "$here/mode/step.diff"
fi
if test ! -d ".blood/pkgs/$digest"; then tools/blood pkg fetch; fi
tools/blood --version
tools/blood check
cmp package.lock research/damping/package.lock
tools/blood --frozen lint > log 2>&1 || { cat log; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' log > findings
if test -s findings; then cat findings; exit 1; fi
tools/blood --frozen test --release --guard --engine native -k 'wave comparison' -k 'vortex'
tools/blood --frozen build challenge.main --opt 3 -o "$stage/wave"
mkdir -p "$dst"
cp wave "$dst/"
