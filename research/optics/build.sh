#!/bin/sh
# Build frozen-reference and current clients outside the main workspace.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 1 && test ! -e "$1" || { echo 'Usage: sh research/optics/build.sh NEW_DIRECTORY' >&2; exit 2; }
case "$1" in /*) dst=$1 ;; *) dst=$PWD/$1 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
cd "$here/../.."
top=$PWD
tool=${OPTICS_BLOOD:-$top/tools/blood}
case "$tool" in /*) ;; *) echo 'Use an absolute path for OPTICS_BLOOD.' >&2; exit 2 ;; esac
version=$("$tool" --version)
case "$version" in
    'blood 0.0.26 '*) lock=$here/versions/verify-0.0.26.lock ;;
    *) lock=$top/research/damping/package.lock ;;
esac
ref=a8f4591673dee9df46d514628acce81c1624a735
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
stage=$(CDPATH='' cd "$scratch" && pwd)
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' "$lock")
test -n "$digest"
mkdir "$stage/bin"
echo "$version"
for variant in before shutter; do
    pkg=$stage/$variant
    mkdir -p "$pkg/shoot"
    cp "$here"/shoot/*.blood "$pkg/shoot/"
    if test "$variant" = before; then
        git archive "$ref" fluid render > "$stage/reference.tar"
        tar -xf "$stage/reference.tar" -C "$pkg"
        cp "$here/legacy/modes.blood" "$pkg/shoot/"
        printf '%s\n' 'Workspace { members: ["fluid","render","shoot"] }' > "$pkg/workspace.blood"
    else
        mkdir "$pkg/fluid" "$pkg/render" "$pkg/judge" "$pkg/versions"
        cp fluid/*.blood "$pkg/fluid/"
        cp render/*.blood "$pkg/render/"
        cp "$here"/judge/*.blood "$pkg/judge/"
        cp "$here"/versions/*.blood "$pkg/versions/"
        sed -e '/^priv fn combine(/,$d' -e 's/^namespace judge$/namespace versions/' "$here/judge/main.blood" > "$pkg/versions/load.blood"
        sed -e '/^@derive/,$d' -e 's/^namespace judge$/namespace versions/' "$here/judge/metrics.blood" > "$pkg/versions/picture.blood"
        printf '%s\n' 'Workspace { members: ["fluid","render","shoot","judge","versions"] }' > "$pkg/workspace.blood"
    fi
    cp "$lock" "$pkg/package.lock"
    if test -d ".blood/pkgs/$digest"; then
        mkdir -p "$pkg/.blood/pkgs"
        cp -R ".blood/pkgs/$digest" "$pkg/.blood/pkgs/"
    fi
    (
        cd "$pkg"
        if test ! -d ".blood/pkgs/$digest"; then "$tool" pkg fetch; fi
        "$tool" check
        cmp package.lock "$lock"
        "$tool" --frozen lint > log 2>&1 || { cat log; exit 1; }
        sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' log > findings
        if test -s findings; then cat findings; exit 1; fi
        "$tool" --frozen build shoot.main --opt 3 -o "$stage/bin/$variant"
        if test "$variant" = shutter; then
            "$tool" --frozen test --release --guard -k 'spatial and temporal errors'
            "$tool" --frozen build judge.main --opt 3 -o "$stage/bin/measure"
            "$tool" --frozen build versions.main --opt 2 -o "$stage/bin/versions"
        fi
    )
done
mkdir -p "$dst"
cp "$stage/bin/"* "$dst/"
