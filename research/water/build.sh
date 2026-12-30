#!/bin/sh
# The same archived library and client inputs for every arm. Alter only a disposable copy.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 2 || { echo 'Usage: sh research/water/build.sh VARIANT NEW_EXECUTABLE' >&2; exit 2; }
arm=$1
case "$arm" in base|no-shift|no-jump|no-limit) ;; *) exit 2 ;; esac
case "$2" in /*) dst=$2 ;; *) dst=$PWD/$2 ;; esac
test ! -e "$dst" && test -d "$(dirname "$dst")" || exit 2
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
cd "$here/../.."
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
stage=$(CDPATH='' cd "$scratch" && pwd)
sh "$here/source.sh" "$stage"
cp "$stage/research/damping/package.lock" "$stage/package.lock"
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' "$stage/package.lock")
test -n "$digest"
if test -d ".blood/pkgs/$digest";then
    mkdir -p "$stage/.blood/pkgs"
    cp -R ".blood/pkgs/$digest" "$stage/.blood/pkgs/"
fi
cd "$stage"
printf '%s\n' 'Workspace { members: ["fluid","demos/waves"] }' > workspace.blood
mv demos/waves/cli.blood cli.orig
for src in probe place shelf mixed nonlinear;do cp "research/balance/driver/$src.blood" demos/waves/;done
cp "$here/relax.blood" fluid/
cp "$here"/driver/*.blood demos/waves/
if test "$arm" != base;then patch -s -p1 < "$here/variants/$arm.diff";fi
if test ! -d ".blood/pkgs/$digest";then tools/blood pkg fetch;fi
tools/blood --version
tools/blood check
cmp package.lock research/damping/package.lock
tools/blood --frozen lint > lint.txt 2>&1 || { cat lint.txt; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' lint.txt > own.txt
if test -s own.txt;then cat own.txt; exit 1;fi
tools/blood --frozen test --engine native --guard --release -k 'pool study'
tools/blood --frozen build waves.main --opt 3 -o pool
mv pool "$dst"
