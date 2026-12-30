#!/bin/sh
# Read the candidate from the library. The before patch applies only to
# the temporary build. The production solver has no benchmark switches.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 2 && test ! -e "$2" || { echo 'Usage: sh weights/build.sh scan|pair NEW_BINARY' >&2; exit 2; }
case "$1" in scan|pair) ;; *) exit 2 ;; esac
case "$2" in /*) dst=$2 ;; *) dst=$PWD/$2 ;; esac
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../../.." && pwd)
tool=${OPTICS_BLOOD:-$root/tools/blood}
case "$tool" in /*) ;; *) echo 'Use an absolute path for OPTICS_BLOOD.' >&2; exit 2 ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
# Include exactly the function used by both spatial filters.
echo '@inline(always)' > weight
sed -n '/^priv fn normal_weight(/,/^}/p' "$root/render/denoise.blood" >> weight
grep -q '^priv fn normal_weight(' weight
if test "$1" = scan; then
    mkdir power
    printf '%s\n' 'Workspace { members: ["power"] }' > workspace.blood
    printf '%s\n' 'Package { name: "power", entry: "power.main" }' > power/package.blood
    { echo 'namespace power'; echo; cat weight; echo; cat "$here/scan.blood.in"; } > power/main.blood
    entry=power.main
else
    mkdir fluid render shoot
    cp "$root"/fluid/*.blood fluid/
    cp "$root"/render/*.blood render/
    cp "$here"/../shoot/*.blood shoot/
    sed '/^priv fn take(/,$d' "$here/../shoot/main.blood" > shoot/settings.blood
    cp "$here/main.blood.in" shoot/main.blood
    patch -s -p1 < "$here/before.diff"
    {
        echo 'namespace optics'
        echo
        cat weight
        echo
        cat "$here/trial.blood.in"
        printf '\n@overflow(wrap)\n'
        sed -n '/^priv fn atrous_svgf_pass(/,/^}/p; /^priv fn filter_capture(/,$p' render/denoise.blood |
            sed -e 's/atrous_svgf_pass/squared_pass/g' -e 's/filter_capture/squared_capture/g' \
                -e 's/filter_serial/squared_serial/g' -e 's/filter_spatial/squared_spatial/g' \
                -e 's/std.f32.pow(ndot,sigma_n)/normal_weight(ndot,sigma_n)/g'
    } > render/squared.blood
    if command -v sha256sum >/dev/null; then sha256sum -c "$here/CLIENT.sha256"
    else shasum -a 256 -c "$here/CLIENT.sha256"; fi
    printf '%s\n' 'Workspace { members: ["fluid","render","shoot"] }' > workspace.blood
    cp "$root/research/damping/package.lock" package.lock
    digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' package.lock)
    test -n "$digest"
    if test -d "$root/.blood/pkgs/$digest"; then
        mkdir -p .blood/pkgs
        cp -R "$root/.blood/pkgs/$digest" .blood/pkgs/
    else
        "$tool" pkg fetch
    fi
    entry=shoot.main
fi
"$tool" --version
"$tool" check
"$tool" --frozen lint > lint.txt 2>&1 || { cat lint.txt; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' lint.txt > findings
if test -s findings; then cat findings; exit 1; fi
"$tool" --frozen build "$entry" --opt 3 -o "$dst"
