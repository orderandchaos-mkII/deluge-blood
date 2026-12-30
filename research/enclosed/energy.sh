#!/bin/sh
# Retain direct field samples per case. The solver receives no reference
# velocities after initialisation. Check existing outputs before scoring.
set -eu
export LC_ALL=C BLOOD_NO_VERDICT_CACHE=1
test "$#" -eq 2 && test ! -e "$2" || {
    echo 'Usage: sh research/enclosed/energy.sh tables|BIN_DIR NEW_DIRECTORY' >&2; exit 2
}
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
tool=$here/../../tools/blood
(
    cd "$here"
    if command -v sha256sum >/dev/null; then sha256sum -c ENERGY.sha256
    else shasum -a 256 -c ENERGY.sha256; fi
)
mkdir -p "$2"
dst=$(CDPATH='' cd "$2" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
if test "$1" = tables; then
    cp "$here/results/sampling.tsv" "$dst/sampling.tsv"
else
    bin=$(CDPATH='' cd "$1" && pwd)
    jobs=${JOBS:-2}
    case "$jobs" in 1|2|3|4|5|6|7|8) ;; *) exit 2 ;; esac
    export bin stage
    awk '$3=="history" && $4=="laplace" && ($5=="unit"||$5=="decay")' "$here/../vortex/cases/reserved" > "$stage/cases"
    test "$(wc -l < "$stage/cases")" -eq 30
    xargs -P "$jobs" -n 6 /bin/sh -c '
        set -eu
        name=$stage/$1-$2-$3-$4-$5-$6
        "$bin/vortex" "$@" energy > "$name"
        test "$(wc -l < "$name")" -eq 4
    ' _ < "$stage/cases"
    tr ' ' '-' < "$stage/cases" > "$stage/order"
    while IFS= read -r key; do cat "$stage/$key"; done < "$stage/order" > "$stage/all"
    awk -F '\t' '$5=="unit"||$5=="decay"' "$here/results/reserved.tsv" > "$stage/controls"
    cut -f1-23 "$stage/all" > "$stage/matched"
    cmp "$stage/controls" "$stage/matched"
    echo "All 120 observations matched the previous 23 fields."
    printf 'n\tseed\tflow\tdivisor\tquarter\tmarker0\tanalytic0\tmarker\tanalytic\n' > "$dst/sampling.tsv"
    cut -f1,2,5-7,24-27 "$stage/all" >> "$dst/sampling.tsv"
fi
cd "$stage"
mkdir -p sampling
cp "$here/sampling.blood.in" sampling/main.blood
printf '%s\n' 'Package { name: "sampling", entry: "sampling.main" }' > sampling/package.blood
printf '%s\n' 'Workspace { members: ["sampling"] }' > workspace.blood
"$tool" check
"$tool" --frozen lint > lint.txt 2>&1 || { cat lint.txt; exit 1; }
if grep -qv '^ok: 0 lint findings$' lint.txt; then cat lint.txt; exit 1; fi
"$tool" --frozen test --release --guard --engine native
"$tool" --frozen build sampling.main --opt 2 -o "$PWD/reduce"
./reduce "$here/results/reserved.tsv" "$dst/sampling.tsv" > "$dst/components.tsv"
cmp "$here/results/sampling.tsv" "$dst/sampling.tsv"
cmp "$here/results/components.tsv" "$dst/components.tsv"
echo 'Verified all 120 measurements and eight summaries of kinetic energy.'
