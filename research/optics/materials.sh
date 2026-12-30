#!/bin/sh
# Validate the fixed settings using the existing release demo. The optional
# second argument names a directory of fresh public materials-* runs.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -ge 1 && test "$#" -le 2 && test ! -e "$1" || { echo 'Usage: sh materials.sh NEW_DIRECTORY [PUBLIC_OUTPUTS]' >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
top=$(CDPATH='' cd "$here/../.." && pwd)
tool=$top/tools/blood
ref=a8f4591673dee9df46d514628acce81c1624a735
mkdir -p "$1"
dst=$(CDPATH='' cd "$1" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
work=$(CDPATH='' cd "$stage" && pwd)
if test "$#" -eq 2; then
    fresh=$(CDPATH='' cd "$2" && pwd)
else
    fresh=$work
    (cd "$top" && "$tool" --frozen build materials.main --opt 3 -o "$work/public")
    for mode in fast final detail; do "$work/public" "$mode" "$fresh/materials-$mode"; done
fi
cd "$top"
git archive "$ref" fluid render demos/materials > "$work/inputs.tar"
tar -xf "$work/inputs.tar" -C "$work"
cp research/damping/package.lock "$work/package.lock"
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' "$work/package.lock")
test -n "$digest"
if test -d ".blood/pkgs/$digest"; then
    mkdir -p "$work/.blood/pkgs"
    cp -R ".blood/pkgs/$digest" "$work/.blood/pkgs/"
fi
cd "$work"
mkdir materials
cp demos/materials/package.blood materials/
sed '/^pub fn main()/,$d' demos/materials/main.blood > materials/scene.blood
sed 's/^namespace shoot$/namespace materials/' "$here/shoot/tuning.blood" > materials/tuning.blood
sed 's/^namespace judge$/namespace materials/' "$here/judge/metrics.blood" > materials/metrics.blood
cp "$here/materials/sample.blood.in" materials/main.blood
printf '%s\n' 'Workspace { members: ["fluid","render","materials"] }' > workspace.blood
if test ! -d ".blood/pkgs/$digest"; then "$tool" pkg fetch; fi
"$tool" check
cmp package.lock "$top/research/damping/package.lock"
"$tool" --frozen lint > log 2>&1 || { cat log; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' log > findings
if test -s findings; then cat findings; exit 1; fi
"$tool" --frozen test --release --guard -k 'spatial and temporal errors'
"$tool" --frozen build materials.main --opt 3 -o "$work/sample"
./sample "$dst" > "$dst/measurements.tsv"
test "$(wc -l < "$dst/measurements.tsv")" -eq 22
for m in water amber oil; do
    cmp "$top/docs/$m.png" "$dst/$m-final.png"
    for mode in fast final detail; do
        cmp "$fresh/materials-$mode/$m-$m.png" "$dst/$m-$mode.png"
    done
done
echo 'All original Final PNGs and all nine public renders match.'
