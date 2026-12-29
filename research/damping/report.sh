#!/bin/sh
# Run the Blood checks and summarizer outside the shipping workspace.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
usage() {
    echo "Usage: sh research/damping/report.sh RUN NEW_REPORT [RELEASE_MEASUREMENTS]" >&2
    echo "       sh research/damping/report.sh tables NEW_REPORT" >&2
    exit 2
}
test "$#" -eq 2 || test "$#" -eq 3 || usage
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../.." && pwd)
if test "$1" = tables; then
    test "$#" -eq 2 || usage
    test -s "$here/results/observations.tsv" || usage
else
    test -s "$1/cases.txt" && test -d "$1/data" || usage
    # A truncated job list must not produce a successful partial report.
    if ! cat "$here/cases.txt" "$here/height.txt" "$here/reserved.txt" | cmp -s - "$1/cases.txt"; then
        grep '^scan 32 1299709 apic 192 0\.015 1$' "$here/cases.txt" | cmp -s - "$1/cases.txt" ||
            { echo 'Expected the full study or the sample manifest' >&2; exit 1; }
    fi
fi
if test "$#" -eq 3; then test -d "$3/bench/motion" || usage; fi
mkdir "$2"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
mkdir "$stage/tools"
cp "$root/tools/blood" "$root/tools/clang-darwin" "$stage/tools/"
cp -R "$here/analysis" "$stage/"
printf '%s\n' 'Workspace { members: ["analysis"] }' > "$stage/workspace.blood"
(
    cd "$stage"
    tools/blood check
    tools/blood --frozen lint
    tools/blood --frozen test --engine native --guard --release
    tools/blood --frozen build damping.main --opt 2 -o report
)
if test "$1" = tables; then
    for file in observations reference transport surface column seeding balance square static paired paired-balance; do
        cp "$here/results/$file.tsv" "$2/"
    done
fi
"$stage/report" "$@"
echo "Report written to $2"
