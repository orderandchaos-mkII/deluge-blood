#!/bin/sh
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
{ test "$#" -eq 1 || { test "$#" -eq 2 && test "$2" = tiles; }; } && test ! -e "$1" || { echo 'Usage: sh orbit/build.sh NEW_DIRECTORY [tiles]' >&2; exit 2; }
client=${2:-orbit}
case "$1" in /*) dst=$1 ;; *) dst=$PWD/$1 ;; esac
r=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
top=$(CDPATH='' cd "$r/../.." && pwd)
tool=$top/tools/blood
(cd "$r"; if command -v sha256sum >/dev/null; then sha256sum -c orbit/PLAN.sha256; else shasum -a 256 -c orbit/PLAN.sha256; fi)
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
cd "$temp"
mkdir fluid render shoot
cp "$top"/fluid/*.blood fluid/
cp "$top"/render/*.blood render/
cp "$r/../damping/package.lock" package.lock
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' package.lock)
test -n "$digest"
if test -d "$top/.blood/pkgs/$digest"; then
    mkdir -p ".blood/pkgs/$digest"
    cp -R "$top/.blood/pkgs/$digest/" ".blood/pkgs/$digest/"
fi
cp "$r"/shoot/*.blood shoot/
sed '/^priv fn take(/,$d' "$r/shoot/main.blood" > shoot/settings.blood
sed 's/^namespace judge$/namespace shoot/' "$r/judge/metrics.blood" > shoot/metrics.blood
cp "$r/$client/main.blood.in" shoot/main.blood
if test "$client" = tiles; then
    cp "$r/tiles/order.blood.in" render/order.blood
else
    cp "$r/orbit/buffers.blood.in" shoot/buffers.blood
fi
printf '%s\n' 'Workspace { members: ["fluid","render","shoot"] }' > workspace.blood
if test ! -d ".blood/pkgs/$digest"; then "$tool" pkg fetch; fi
"$tool" --version
"$tool" check
cmp package.lock "$r/../damping/package.lock"
"$tool" --frozen lint > log 2>&1 || { cat log; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' log > findings
if test -s findings; then cat findings; exit 1; fi
"$tool" --frozen test --engine native --guard --release -k 'spatial and temporal errors' -k 'linear workspace'
"$tool" --frozen build shoot.main --opt 3 -o "$PWD/$client"
mkdir -p "$dst"
cp "$client" "$dst/"
