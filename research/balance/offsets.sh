#!/bin/sh
# Manufacture a known uniform air pressure in two isolated projections.
# No source in the library or the original five study builds is modified.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
usage() { echo 'Usage: sh research/balance/offsets.sh tables|run NEW_DIRECTORY' >&2; exit 2; }
test "$#" -eq 2 && test ! -e "$2" && test -d "$(dirname "$2")" || usage
case "$1" in tables|run) ;; *) usage ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
mkdir "$stage/tools" "$stage/analysis" "$stage/results"
cp "$root/tools/blood" "$root/tools/clang-darwin" "$stage/tools/"
cp "$here/analysis/package.blood" "$here/analysis/read.blood" "$here/analysis/stats.blood" "$here/offsets/summary.blood" "$stage/analysis/"
printf '%s\n' 'Workspace { members: ["analysis"] }' > "$stage/workspace.blood"
(
    cd "$stage"
    tools/blood check
    tools/blood --frozen lint
    tools/blood --frozen test --engine native --guard --release
    tools/blood --frozen build balance.main --opt 2 -o reduce
)
if test "$1" = tables; then
    cp "$here/results/offsets/absolute.tsv" "$here/results/offsets/current.tsv" "$stage/results/"
else
    for arm in absolute current; do
        mkdir -p "$stage/$arm/fluid" "$stage/$arm/tools"
        cp "$stage/tools/"* "$stage/$arm/tools/"
        (
            cd "$stage/$arm"
            printf '%s\n' 'Workspace { members: ["fluid"] }' > workspace.blood
            for f in "$root"/fluid/*.blood; do
                case "$f" in *_tests.blood|*/package.blood) continue ;; esac
                cp "$f" fluid/
            done
            printf '%s\n' 'Package { name: "deluge", entry: "deluge.main", caps: [.Scheduler, .Stdio] }' > fluid/package.blood
            cp "$here/offsets/measure.blood" fluid/
            if test "$arm" = absolute; then patch -s -p1 < "$here/variants/absolute.diff"; fi
            # Override only the boundary data at the point where the
            # curvature estimate is known, before any pressure scaling.
            awk '{print} $0=="    predict_capillary_jump(mut s.surface_pressure,g,s.velocity,dt)" {
                    print "    for row in mut s.surface_pressure.rows { row.jump = 1.0 }"
                    matches++
                } END {exit !(matches==1)}' fluid/capillary.blood > input
            mv input fluid/capillary.blood
            tools/blood check
            tools/blood --frozen lint
            tools/blood --frozen build deluge.main --opt 2 -o offset
            ./offset > "$stage/results/$arm.tsv"
        )
    done
fi
"$stage/reduce" "$stage/results" "$stage/results"
mkdir "$2"
cp "$stage/results/"*.tsv "$2/"
echo "Checked 180 pairs with prescribed boundary pressure ($1)."
