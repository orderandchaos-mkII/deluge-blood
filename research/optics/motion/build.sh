#!/bin/sh
# Keep the aquarium, simulation and lights pinned while swapping renderer clients.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 2 && test ! -e "$2" || { echo 'Usage: sh build.sh reference|current|measure NEW_BINARY' >&2; exit 2; }
case "$1" in reference|current|measure) ;; *) exit 2 ;; esac
case "$2" in /*) dst=$2 ;; *) dst=$PWD/$2 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
top=$(CDPATH='' cd "$here/../../.." && pwd)
tool=$top/tools/blood
ref=a8f4591673dee9df46d514628acce81c1624a735
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$top"
if test "$1" = reference; then
    git archive "$ref" demos/showcase fluid render > "$work/inputs.tar"
else
    git archive "$ref" demos/showcase > "$work/inputs.tar"
    mkdir "$work/fluid" "$work/render"
    cp fluid/*.blood "$work/fluid/"
    cp render/*.blood "$work/render/"
fi
tar -xf "$work/inputs.tar" -C "$work"
cp research/damping/package.lock "$work/"
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' research/damping/package.lock)
test -n "$digest"
if test -d ".blood/pkgs/$digest"; then
    mkdir -p "$work/.blood/pkgs"
    cp -R ".blood/pkgs/$digest" "$work/.blood/pkgs/"
fi
cd "$work"
mkdir showcase
cp demos/showcase/package.blood showcase/
cp "$here/$1.blood.in" showcase/main.blood
if test "$1" = measure; then
    sed 's/^namespace judge$/namespace showcase/' "$here/../judge/metrics.blood" > showcase/metrics.blood
    sed -e '/^priv fn row(/,$d' -e 's/^namespace judge$/namespace showcase/' -e 's/\.Aces/.AgX/' "$here/../judge/main.blood" > showcase/images.blood
    sed -n '/^priv fn upright(/,/^}/p' "$here/../judge/main.blood" >> showcase/images.blood
else
    cp "$here/base.blood.in" showcase/base.blood
    cp demos/showcase/studio.blood showcase/
    src=demos/showcase/v1_reel.blood
    {
        echo 'namespace showcase'
        sed -n '/^priv fn caustics_env(/,/^}/p' "$src"
        sed -n '/^priv fn studio_floor(/,/^}/p' demos/showcase/main.blood
        sed -n '/^priv fn coordinates(/,/^}/p' "$here/../shoot/frames.blood"
        if test "$1" = reference; then
            sed -n '/^priv fn step_until(/,/^}/p' demos/showcase/main.blood
            echo 'priv fn tank() -> deluge.Solver {'
            sed -n '/^pub fn run_caustics(/,/^    let sky = sunset_sky()/p' "$src" | sed -n '/^    let grid = /,/^    let sky = /{ /^    let sky = /!p; }'
            echo '    sim'
            echo '}'
        fi
        echo 'priv fn glass_water() -> optics.Liquid {'
        sed -n '/^pub fn run_caustics(/,/^}/p' "$src" | sed -n '/^    let liquid = /,/^    }/p'
        echo '    liquid'
        echo '}'
        echo 'priv fn photons() -> optics.CausticSettings {'
        sed -n '/^pub fn run_caustics(/,/^}/p' "$src" | sed -n '/^    let caustic_opt = /,/^    }/p'
        echo '    caustic_opt'
        echo '}'
    } > showcase/scene.blood
    sed 's/^namespace shoot$/namespace showcase/' "$here/../shoot/tuning.blood" > showcase/tuning.blood
fi
printf '%s\n' 'Workspace { members: ["fluid","render","showcase"] }' > workspace.blood
if test ! -d ".blood/pkgs/$digest"; then "$tool" pkg fetch; fi
"$tool" check
cmp package.lock "$top/research/damping/package.lock"
"$tool" --frozen lint > log 2>&1 || { cat log; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' log > findings
if test -s findings; then cat findings; exit 1; fi
if test "$1" = measure; then "$tool" --frozen test --guard --release -k 'spatial and temporal errors'; fi
"$tool" --frozen build showcase.main --opt 3 -o "$dst"
