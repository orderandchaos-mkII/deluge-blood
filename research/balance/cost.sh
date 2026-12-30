#!/bin/sh
# Summarize a timing run using the same paired statistics as the study.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 2 && test -s "$1" && test ! -e "$2" || {
    echo 'Usage: sh research/balance/cost.sh TIMES_OR_COUNTERS_TSV NEW_DIRECTORY' >&2
    exit 2
}
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
mkdir "$stage/analysis" "$stage/tools"
cp "$here/../../tools/blood" "$here/../../tools/clang-darwin" "$stage/tools/"
cp "$here/analysis/package.blood" "$here/analysis/stats.blood" "$here/analysis/read.blood" "$here/timing.blood" "$stage/analysis/"
printf '%s\n' 'Workspace { members: ["analysis"] }' > "$stage/workspace.blood"
(
    cd "$stage"
    tools/blood check
    tools/blood --frozen lint
    tools/blood --frozen test --engine native --guard --release
    tools/blood --frozen build balance.main --opt 2 -o cost
)
mkdir "$2"
"$stage/cost" "$1" "$2"
