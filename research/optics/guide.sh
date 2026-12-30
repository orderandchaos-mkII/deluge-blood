#!/bin/sh
# Build an offline, script-free comparison of the pixels used for timing.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
motion=0
if test "$#" -eq 3 && test "$1" = motion; then motion=1; shift; fi
test "$#" -eq 2 && test -d "$1" && test ! -e "$2" || { echo 'Usage: sh research/optics/guide.sh [motion] IMAGE_DIRECTORY NEW_HTML' >&2; exit 2; }
pics=$(CDPATH='' cd "$1" && pwd)
case "$2" in /*) dst=$2 ;; *) dst=$PWD/$2 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
tool=$here/../../tools/blood
# Check the retained measurements as well as the PNGs supplied by the caller.
(
    cd "$here"
    if command -v sha256sum >/dev/null; then sha256sum -c guide/TABLES.sha256
    else shasum -a 256 -c guide/TABLES.sha256; fi
)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir guide
cp "$here"/guide/*.blood guide/
printf '%s\n' 'Workspace { members: ["guide"] }' > workspace.blood
"$tool" check
"$tool" --frozen lint
"$tool" --frozen test --release --guard --engine native
"$tool" --frozen build lighttable.main --opt 2 -o "$PWD/generate"
if test "$motion" = 1; then
    ./generate motion "$pics" "$here/motion/results" "$here/guide/motion.html.in" page.html
else
    ./generate "$pics" "$here/results" "$here/guide/index.html.in" page.html
fi
test -s page.html
mv page.html "$dst"
