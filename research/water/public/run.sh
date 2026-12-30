#!/bin/sh
# Build a separate Blood client. Leave every file in fluid/ untouched.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
usage() {
    echo 'Usage: sh research/water/public/run.sh NEW_DIRECTORY [motion [WORKERS]]' >&2
    exit 2
}
case "$#" in
    1) group=first ;;
    2|3) test "$2" = motion || usage; group=motion ;;
    *) usage ;;
esac
test ! -e "$1" && test -d "$(dirname "$1")" || usage
workers=${3:-1}
case "$workers" in 0*|''|*[!0-9]*) usage ;; esac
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
    mkdir facecheck
    cp "$here"/*.blood facecheck/
    printf '%s\n' 'Workspace { members: ["fluid","facecheck"] }' > workspace.blood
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
    tools/blood --frozen test --engine native --guard --release -k 'public face check'
    tools/blood --frozen build facecheck.main --opt 3 -o run
    if test "$group" = first; then
        ./run
        test "$(wc -l < cases.tsv)" -eq 321
        test "$(wc -l < groups.tsv)" -eq 33
        test "$(wc -l < controls.tsv)" -eq 481
        test "$(wc -l < settings.tsv)" -eq 49
    else
        awk 'BEGIN { for (j=0;j<36;j++) print j }' > jobs
        xargs -L 1 -P "$workers" sh -c '
            set -eu
            ./run motion "$1" > "$1.tsv"
            test "$(wc -l < "$1.tsv")" -eq 35
        ' sh < jobs
        head -1 0.tsv > header
        cat header > motion.tsv
        while IFS= read -r i; do
            head -1 "$i.tsv" |cmp - header
            tail -n +2 "$i.tsv" >> motion.tsv
        done < jobs
        test "$(wc -l < motion.tsv)" -eq 1225
    fi
)
mkdir "$1"
if test "$group" = motion; then
    cp "$stage/motion.tsv" "$1/"
else
    cp "$stage/cases.tsv" "$stage/groups.tsv" "$stage/controls.tsv" "$stage/settings.tsv" "$1/"
fi
