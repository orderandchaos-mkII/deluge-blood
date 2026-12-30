#!/bin/sh
# Add the read-only probes and study entry point in an isolated workspace.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
usage() {
    echo "Usage: sh research/balance/build.sh NEW_EXECUTABLE [baseline|current|absolute|volume|threshold|checkout]" >&2
    exit 2
}
test "$#" -eq 1 || test "$#" -eq 2 || usage
kind=${2:-baseline}
case "$kind" in baseline|current|absolute|volume|threshold|checkout) ;; *) usage ;; esac
case "$1" in /*) dest=$1 ;; *) dest=$PWD/$1 ;; esac
test ! -e "$dest" && test -d "$(dirname "$dest")" || { echo 'Expected a new file in an existing directory' >&2; exit 2; }
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
cd "$here/../.."
rev=34009a1bedb28b2fd2f7a9df506074b8270faeb6
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$(CDPATH='' cd "$work" && pwd)
# Only the live regression uses the checkout's demo. The paired
# experiments use the same tagged demo and test dependency in both arms.
if test "$kind" = checkout; then
    mkdir -p "$stage/tools" "$stage/fluid" "$stage/demos/waves" "$stage/research/damping"
    cp tools/blood tools/clang-darwin "$stage/tools/"
    cp fluid/*.blood "$stage/fluid/"
    # The study supplies its own main and calls the original wave driver.
    for source in demos/waves/*.blood; do
        if test "$source" != demos/waves/cli.blood; then cp "$source" "$stage/demos/waves/"; fi
    done
    if test -s package.lock; then
        # The test package is tied to the active compiler. Copy its
        # exact record from this checkout for the live regression.
        {
            printf 'Lock {\n  deps: [\n    LockedDep {\n'
            sed -n '/^      name: "verify"$/,/^    }$/p' package.lock
            printf '  ]\n}\n'
        } > "$stage/research/damping/package.lock"
    else
        # Standalone research archive with the original dependency.
        cp research/damping/package.lock "$stage/research/damping/"
    fi
elif test -d "$here/base";then
    cp -R "$here/base/." "$stage/"
else
    test "$(git rev-parse 'v1.2.2^{commit}')" = "$rev"
    git archive "$rev" fluid demos/waves tools/blood tools/clang-darwin research/damping/package.lock > "$stage/in.tar"
    tar -xf "$stage/in.tar" -C "$stage"
fi
if test "$kind" = current || test "$kind" = absolute; then
    # Keep the same demo, dependencies and diagnostics in both arms.
    mv "$stage/fluid" "$stage/baseline"
    mkdir "$stage/fluid"
    cp fluid/*.blood "$stage/fluid/"
fi
case "$kind" in
    absolute|volume|threshold)
        (cd "$stage" && patch -s -p1 < "$here/variants/$kind.diff") ;;
esac
printf '%s\n' 'Workspace { members: ["fluid","demos/waves"] }' > "$stage/workspace.blood"
cp "$stage/research/damping/package.lock" "$stage/package.lock"
digest=$(awk -F'"' '/hash: "blake3:/ { print substr($2,8) }' "$stage/package.lock")
test -n "$digest"
if test -d ".blood/pkgs/$digest"; then
    mkdir -p "$stage/.blood/pkgs"
    cp -R ".blood/pkgs/$digest" "$stage/.blood/pkgs/"
else
    (cd "$stage" && tools/blood pkg fetch)
fi
cd "$stage"
cp "$here/inspect.blood" fluid/
cp "$here"/driver/*.blood demos/waves/
if test "$kind" != checkout; then
    # The tagged v1.2.2 demo still exports the driver as main.
    sed 's/^pub fn main()/priv fn wave_main()/' demos/waves/main.blood > original
    mv original demos/waves/main.blood
fi
tools/blood --version
tools/blood check
cmp package.lock research/damping/package.lock
tools/blood --frozen lint > lint.log 2>&1 || { cat lint.log; exit 1; }
sed -E '/^([.]blood\/pkgs\/|verify\.).*: advice lint\[/d; /^ok: 0 lint findings$/d' lint.log > findings.log
if test -s findings.log;then cat findings.log;exit 1;fi
tools/blood --frozen test --engine native --guard --release -k 'balance study'
tools/blood --frozen build waves.main --opt 3 -o study
mv study "$dest"
