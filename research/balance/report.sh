#!/bin/sh
# Check the published observations, or analyse a fresh replay. No Git tags
# or external packages are needed for the table and figure checks.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
usage() {
    echo 'Usage: sh research/balance/report.sh tables|release|RAW_DIRECTORY NEW_REPORT' >&2
    exit 2
}
test "$#" -eq 2 && test ! -e "$2" && test -d "$(dirname "$2")" || usage
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../.." && pwd)
case "$1" in tables|release) ;; *) test -d "$1" || usage ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
mkdir "$stage/tools" "$stage/raw" "$stage/report"
cp "$root/tools/blood" "$root/tools/clang-darwin" "$stage/tools/"
cp -R "$here/analysis" "$stage/"
if test "$1" = release; then
    # Include the live probes in a shallow checkout. Never substitute
    # their output for the measurements used in the published figures.
    sh "$here/build.sh" "$stage/probe" checkout
    for group in sweep shelf; do
        sh "$here/run.sh" "$group" "$stage/probe" "$stage/$group"
        cp "$stage/$group/$group.tsv" "$stage/report/$group.tsv"
    done
fi
printf '%s\n' 'Workspace { members: ["analysis"] }' > "$stage/workspace.blood"
cp "$here/../damping/results/square.tsv" "$stage/raw/"
for gz in "$here"/results/observations/*.tsv.gz; do
    file=${gz##*/}
    name=${file%.gz}
    if test "$1" = tables || test "$1" = release; then
        gzip -dc "$gz" > "$stage/raw/$name"
    else
        test -s "$1/$name" || { echo "Missing observation file $name" >&2; exit 1; }
        cp "$1/$name" "$stage/raw/"
    fi
done
(
    cd "$stage"
    if test "$1" = tables || test "$1" = release; then
        (cd raw && if command -v sha256sum >/dev/null; then
            sha256sum -c "$here/results/SHA256SUMS"
        else
            shasum -a 256 -c "$here/results/SHA256SUMS"
        fi)
    fi
    tools/blood check
    tools/blood --frozen lint
    tools/blood --frozen test --engine native --guard --release
    tools/blood --frozen build balance.main --opt 2 -o reduce
    if test "$1" = release; then ./reduce raw report --live; else ./reduce raw report; fi
)
mkdir "$2"
cp "$stage"/report/* "$2/"
echo "Report written to $2"
