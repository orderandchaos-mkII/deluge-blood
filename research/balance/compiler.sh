#!/bin/sh
# Compare the wave demo across toolchains, controlling for its initial state.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
usage() {
    echo 'Usage: sh research/balance/compiler.sh build NEW_DRIVER | compare FIRST_DRIVER SECOND_DRIVER NEW_DIRECTORY' >&2
    exit 2
}
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
root=$(CDPATH='' cd "$here/../.." && pwd)
absolute_path() { case "$1" in /*) printf '%s\n' "$1";; *) printf '%s/%s\n' "$PWD" "$1";; esac; }
build() {
    binary=$(absolute_path "$1")
    test ! -e "$binary" && test -d "$(dirname "$binary")" || usage
    tmp=$(mktemp -d)
    dest=$(CDPATH='' cd "$tmp" && pwd)
    trap 'rm -rf "$dest"' EXIT
    cd "$root"
    mkdir -p "$dest/fluid" "$dest/demos/waves" "$dest/tools"
    cp tools/blood tools/clang-darwin "$dest/tools/"
    cp "$here/compiler.blood" "$dest/demos/waves/"
    for f in fluid/*.blood; do
        case "$f" in *_tests.blood|*/package.blood) continue;; esac
        cp "$f" "$dest/fluid/"
    done
    printf '%s\n' 'Workspace { members: ["fluid","demos/waves"] }' > "$dest/workspace.blood"
    printf '%s\n' 'Package { name: "deluge", caps: [.Scheduler] }' > "$dest/fluid/package.blood"
    for f in demos/waves/*.blood; do
        awk '
        /^(priv|pub) fn (standing|wave_controls|wave_main|transfer_run|main)\(/ { sub(/needs \{ std.sys.Stdio/,"needs { std.sys.Fs, std.sys.Stdio") }
        /^    if report is \.Sustained \{ count, \.\. \} \{ assert window.number == count\+1/ { print "    save_final(s)?" }
        {print}
        /^    assert n0 == n\*n\*4\*width$/ {print "    freeze_inputs(mut s,k,base)?"}
        ' "$f" > "$dest/$f"
    done
    test "$(grep -c 'freeze_inputs(mut s,k,base)' "$dest/demos/waves/main.blood")" = 1
    test "$(grep -c 'save_final(s)' "$dest/demos/waves/main.blood")" = 1

    cd "$dest"
    tools/blood --version
    tools/blood check
    tools/blood --frozen lint
    tools/blood --frozen build waves.main --opt 3 -o run
    mv run "$binary"
}

# The drivers write only to their own working directories. Use a fresh
# copy of the original state for each crossing between toolchains.
launch() {
    folder=$1
    input=$2
    driver=$3
    shift 3
    mkdir "$folder"
    (
        cd "$folder"
        if test "$input" = native; then
            : > source.ckp
        else
            ln -s "../$input/initial.ckp" source.ckp
            ln -s "../$input/trig.bin" source.bin
        fi
        "$driver" "$@" > wave.csv
        test -s final.bin
        if test "$input" != native; then
            cmp "../$input/final.bin" final.bin
        fi
    )
}
trial() {
    name=$1
    shift
    echo "Checking $name"
    mkdir "$name"
    (
        cd "$name"
        launch a native "$a" "$@"
        launch b native "$b" "$@"
        launch a-on-b a "$b" "$@"
        launch b-on-a b "$a" "$@"
    )
}
case ${1:-} in
    build)
        test "$#" -eq 2 || usage
        build "$2" ;;
    compare)
        test "$#" -eq 4 && test -f "$2" && test -x "$2" && test -f "$3" && test -x "$3" || usage
        a=$(absolute_path "$2")
        b=$(absolute_path "$3")
        mkdir "$4"
        cd "$4"
        trial pic transfer 16 1 0 0 0
        trial transfer transfer 16 1 519 1 1 96 0.01 gravity
        trial phase-apic transfer 32 8 93871 apic 0
        trial phase-filtered transfer 32 8 93871 1 1
        trial phase-blend transfer 48 8 93871 0.98 0
        echo 'All ten final checkpoint comparisons passed.' ;;
    *) usage ;;
esac
