#!/bin/sh
# Only the archived fluid package and the local impulse probe are compiled.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
{ test "$#" -eq 1 || test "$#" -eq 2; } && test ! -e "$1" && test -d "$(dirname "$1")" || {
    echo 'Usage: sh research/water/impulse/run.sh NEW_DIRECTORY [base|local|inner|modes]' >&2
    exit 2
}
arm=${2:-base}
case "$arm" in base|local|inner|modes) ;; *) exit 2 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
sh "$here/../source.sh" "$stage"
(
    cd "$stage"
    cp research/damping/package.lock .
    digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' package.lock)
    test -n "$digest"
    case "$arm" in inner|local) patch -s -p1 < "$here/$arm.diff" ;; esac
    mkdir impulse
    cp "$here/grid.blood" fluid/measurement.blood
    cp "$here/main.blood" "$here/package.blood" impulse/
    printf '%s\n' 'Workspace { members: ["fluid","impulse"] }' > workspace.blood
    if test -d "$root/.blood/pkgs/$digest";then
        mkdir -p .blood/pkgs
        cp -R "$root/.blood/pkgs/$digest" .blood/pkgs/
    else
        tools/blood pkg fetch
    fi
    tools/blood --version
    tools/blood check
    cmp package.lock research/damping/package.lock
    tools/blood --frozen lint > lint.txt 2>&1 || { cat lint.txt; exit 1; }
    sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' lint.txt > own.txt
    if test -s own.txt;then cat own.txt; exit 1;fi
    tools/blood --frozen test --engine native --guard --release -k 'impulse study'
    tools/blood --frozen build impulse.main --opt 3 -o probe
    if test "$arm" = modes; then
        ./probe modes > impulse.tsv
        test "$(wc -l < impulse.tsv)" -eq 61
    else
        ./probe > impulse.tsv
        test "$(wc -l < impulse.tsv)" -eq 109
    fi
)
mkdir "$1"
cp "$stage/impulse.tsv" "$1/"
