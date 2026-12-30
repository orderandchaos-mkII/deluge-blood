#!/bin/sh
# Only the clients are patched. Build the library as it appears in the workspace.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 1 && test ! -e "$1" || { echo 'Usage: sh research/enclosed/build.sh NEW_DIRECTORY' >&2; exit 2; }
case "$1" in /*) dst=$1 ;; *) dst=$PWD/$1 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
study=$here/../vortex
cd "$here/../.."
tool=$PWD/tools/blood
sh "$study/inputs.sh" >/dev/null
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
stage=$(CDPATH='' cd "$scratch" && pwd)
mkdir "$stage/fluid" "$stage/bin"
cp fluid/*.blood "$stage/fluid/"
cp research/damping/package.lock "$stage/package.lock"
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' "$stage/package.lock")
test -n "$digest"
if test -d ".blood/pkgs/$digest"; then
    mkdir -p "$stage/.blood/pkgs"
    cp -R ".blood/pkgs/$digest" "$stage/.blood/pkgs/"
fi
cd "$stage"
mkdir -p vortex cube series
cp "$study"/driver/*.blood vortex/
cp "$study"/cube/probe/*.blood cube/
cp "$study"/cube/reference/*.blood series/
patch -s -p1 < "$here/clients.diff"
patch -s -p1 < "$here/energy.diff"
for part in vortex cube; do
    { echo "namespace $part"; echo; cat "$here/drift.blood.in"; } > "$part/drift.blood"
done
printf '%s\n' 'Workspace { members: ["fluid","vortex","cube","series"] }' > workspace.blood
if test ! -d ".blood/pkgs/$digest"; then "$tool" pkg fetch; fi
"$tool" --version
"$tool" check
cmp package.lock "$here/../damping/package.lock"
"$tool" --frozen lint > log 2>&1 || { cat log; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' log > findings
if test -s findings; then cat findings; exit 1; fi
"$tool" --frozen test --engine native --guard --release -k 'enclosed'
for client in vortex cube series; do
    "$tool" --frozen build "$client.main" --opt 3 -o "$stage/bin/$client"
done
mkdir -p "$dst"
cp bin/vortex bin/cube bin/series "$dst/"
