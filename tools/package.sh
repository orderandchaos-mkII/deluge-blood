#!/bin/sh
# Package only the two Blood libraries and their tests, launcher and docs.
# Input names, order and timestamps are stable across runs on a given host.
set -eu
[ "$#" -le 1 ] || { echo 'Usage: tools/package.sh [DESTINATION]' >&2; exit 2; }
dest=${1:-.work}
case "$dest" in /*) ;; *) dest="$PWD/$dest" ;; esac
cd "$(dirname "$0")/.."
export LC_ALL=C TZ=UTC
umask 022
mkdir -p .work "$dest"
stage=$(mktemp -d .work/package.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
version=$(awk -F'"' '/^    version: / {print $2}' fluid/package.blood)
printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'
for manifest in render extras/cabi extras/gpu; do
    grep -Fxq "    version: \"$version\"" "$manifest/package.blood" || { echo "Version mismatch in $manifest" >&2; exit 1; }
done
for package in fluid render; do
    grep -Fxq "pub const VERSION: str = \"$version\"" "$package/error.blood" || { echo "Version mismatch in $package" >&2; exit 1; }
done
name="deluge-blood-$version"
root=$stage/$name
mkdir -p "$root/fluid" "$root/render" "$root/tools" "$root/docs"
cp fluid/*.blood "$root/fluid/"
cp render/*.blood "$root/render/"
cp tools/blood tools/clang-darwin "$root/tools/"
cp LICENSE "$root/"
cp docs/column.svg docs/gravity.svg docs/stability.svg docs/transfer.svg docs/accuracy.svg \
    docs/damping.svg docs/depth-noise.svg docs/balance.svg docs/mixed-waves.svg \
    docs/elevator.jpg docs/elevator-mobile.jpg docs/elevator-lighting.jpg \
    docs/water.png docs/amber.png docs/oil.png "$root/docs/"
# Source-only links in the standalone copy should still open the demos and experiments.
url="https://github.com/orderandchaos-mkII/deluge-blood/tree/v$version"
for doc in README.md API.md ROADMAP.md CHANGELOG.md docs/AUDIT.md docs/FREE_SURFACE.md docs/STABILITY.md docs/TRANSFER.md docs/ACCURACY.md docs/DAMPING.md docs/BALANCE.md; do
    sed -E "s%\\]\\((\\.\\./)?(demos/|research/|extras/|tools/(verify-release|measure|package)\\.sh)%]($url/\\2%g" "$doc" > "$root/$doc"
done
printf 'Workspace {\n    members: ["fluid", "render"]\n}\n' > "$root/workspace.blood"
(
    cd "$root"
    tools/blood pkg lock
)
# Refuse any unexpected dependencies or drift from the pinned test library.
[ "$(grep -c 'LockedDep {' "$root/package.lock")" -eq 1 ]
sed -n '/^      name: "verify"$/,/^    }$/p' package.lock > "$stage/pinned"
sed -n '/^      name: "verify"$/,/^    }$/p' "$root/package.lock" > "$stage/locked"
[ -s "$stage/pinned" ] && cmp "$stage/pinned" "$stage/locked" || { echo 'Test dependency differs from package.lock' >&2; exit 1; }
(
    cd "$stage"
    find "$name" -name .blood -prune -o -type f -print > members
    sort members > sorted
    while IFS= read -r file; do touch -t 198001010000.00 "$file"; done < sorted
    zip -X -9 -q "$name.zip" -@ < sorted
    unzip -tq "$name.zip"
)
mv "$stage/$name.zip" "$dest/$name.zip"
echo "$dest/$name.zip"
