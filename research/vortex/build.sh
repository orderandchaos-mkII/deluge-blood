#!/bin/sh
# Build research clients in an isolated copy of Deluge v1.2.3.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
variant=${2:-trial}
case "$variant" in trial|pristine) ;; *) exit 2 ;; esac
test "$#" -ge 1 && test "$#" -le 2 && test ! -e "$1" || { echo 'Usage: sh research/vortex/build.sh NEW_DIRECTORY [pristine]' >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
case "$1" in /*) dst=$1 ;; *) dst=$PWD/$1 ;; esac
cd "$here/../.."
sh "$here/inputs.sh" > /dev/null
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
stage=$(CDPATH='' cd "$scratch" && pwd)
sh "$here/source.sh" "$stage"
cp "$stage/research/damping/package.lock" "$stage/package.lock"
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' "$stage/package.lock")
test -n "$digest"
if test -d ".blood/pkgs/$digest"; then
    mkdir -p "$stage/.blood/pkgs"
    cp -R ".blood/pkgs/$digest" "$stage/.blood/pkgs/"
fi
cd "$stage"
mkdir vortex cube series challenge bin
printf '%s\n' 'Workspace { members: ["fluid","vortex","cube","series","challenge"] }' > workspace.blood
cp "$here"/cube/reference/*.blood series/
mkdir -p clients/driver clients/cube/probe clients/paths clients/waves
cp "$here"/driver/*.blood clients/driver/
cp "$here"/cube/probe/*.blood clients/cube/probe/
cp "$here"/paths/*.blood clients/paths/
cp "$here"/waves/*.blood clients/waves/
if test "$variant" = pristine; then
    # Only the clients change. No patches or files are added to fluid/.
    (cd clients && patch -s -p1 < "$here/pristine.diff" && patch -s -p1 < "$here/waves/pristine.diff")
else
    cp "$here"/support.blood "$here"/trial.blood "$here"/spline.blood "$here"/vortex_tests.blood fluid/
    patch -s -p1 < "$here/probes.diff"
fi
cp clients/driver/*.blood vortex/
cp clients/cube/probe/*.blood cube/
cp clients/waves/*.blood challenge/
if test ! -d ".blood/pkgs/$digest"; then tools/blood pkg fetch; fi
check_inputs() {
    tools/blood check
    cmp package.lock research/damping/package.lock
    tools/blood --frozen lint > lint.txt 2>&1 || { cat lint.txt; exit 1; }
    sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' lint.txt > own.txt
    if test -s own.txt; then cat own.txt; exit 1; fi
}
tools/blood --version
check_inputs
tools/blood --frozen test --engine native --guard --release
for client in vortex cube series challenge; do
    tools/blood --frozen build "$client.main" --opt 3 -o "bin/$client"
done
# Reuse exactly the same measurement and analytic field for the longer runs.
cp clients/paths/*.blood vortex/
check_inputs
tools/blood --frozen test --engine native --guard --release -k 'vortex path'
tools/blood --frozen build vortex.main --opt 3 -o bin/paths
if test "$variant" = trial; then
    cp "$here/paths/dye/track.blood" vortex/
    patch -s -p1 < "$here/paths/dye/tracker.diff"
    check_inputs
    tools/blood --frozen test --engine native --guard --release -k 'dye interpolants'
    tools/blood --frozen build vortex.main --opt 3 -o bin/dye
    mv vortex/track.blood clients/
    cp clients/paths/main.blood vortex/
    patch -s -p1 < "$here/paths/control.diff"
    check_inputs
    tools/blood --frozen build vortex.main --opt 3 -o bin/control
    cp "$here/trial.blood" fluid/
    patch -s -p1 < "$here/waves/clock.diff"
    check_inputs
    tools/blood --frozen build challenge.main --opt 3 -o bin/clock
else
    patch -s -p1 < "$here/cube/blend.diff"
    patch -s -p1 < "$here/steps/half.diff"
    check_inputs
    tools/blood --frozen build cube.main --opt 3 -o bin/blend
    tools/blood --frozen build challenge.main --opt 3 -o bin/half
fi
mkdir "$dst"
cp bin/vortex bin/cube bin/series bin/paths bin/challenge "$dst/"
if test "$variant" = trial; then
    cp bin/control bin/dye bin/clock "$dst/"
else
    cp bin/blend bin/half "$dst/"
fi
printf '%s\n' "$variant" > "$dst/variant"
