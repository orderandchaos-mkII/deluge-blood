#!/bin/sh
# Parallelize across independent serial simulations only. Collect in manifest order.
set -eu
export LC_ALL=C
test "$#" -eq 3 && test -d "$1" && test ! -e "$3" || {
    echo 'Usage: sh research/vortex/run.sh BIN_DIR all|pristine|reserved|development|cube|paths|control|dye|waves|clock NEW_DIRECTORY' >&2
    exit 2
}
bin=$(CDPATH='' cd "$1" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
jobs=${JOBS:-4}
case "$jobs" in *[!0-9]*|0*|'') echo "Invalid JOBS" >&2; exit 2 ;; esac
variant=$(cat "$bin/variant")
case "$variant/$2" in
    pristine/pristine|pristine/waves) ;;
    trial/pristine|pristine/*) echo "Wrong binaries for $2" >&2; exit 2 ;;
    trial/*) ;;
    *) exit 2 ;;
esac
case "$2" in
    pristine) sets='reserved cube paths waves development' ;;
    all) sets='reserved cube paths control dye waves clock development' ;;
    reserved|development|cube|paths|control|dye|waves|clock) sets=$2 ;;
    *) exit 2 ;;
esac
sh "$here/inputs.sh" > /dev/null
mkdir "$3"
dst=$(CDPATH='' cd "$3" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
dir=$(CDPATH='' cd "$work" && pwd)
export bin dir
for group in $sets; do
    echo "Running $group with $jobs workers"
    out=$dir/$group
    export out group
    mkdir "$out"
    case "$group" in
        waves|clock)
            cases=$here/waves/cases
            if test "$group" = clock; then cases=$here/waves/clock; fi
            header=$here/waves/header
            fields=5
            ;;
        reserved|development)
            cases=$here/cases/$group
            header=$here/cases/header
            fields=6
            ;;
        cube|paths|control|dye)
            client=$group
            if test "$group" = control || test "$group" = dye; then client=paths; fi
            cases=$here/$client/cases
            if test "$group" = control || test "$group" = dye; then cases=$here/paths/control; fi
            header=$here/$client/header
            if test "$group" = dye; then header=$here/paths/dye/header; fi
            fields=3
            if test "$group" = cube; then
                mkdir "$dir/fields"
                "$bin/series" "$dir/fields" > "$dst/reference.tsv"
                test "$(wc -l < "$dst/reference.tsv")" -eq 9
            fi
            ;;
    esac
    if test "$variant" = pristine; then
        awk '($3=="release" && (NF==3 || $4=="volume")) || (NF==5 && $5=="release")' "$cases" > "$out/cases"
        cases=$out/cases
    fi
    xargs -P "$jobs" -n "$fields" /bin/sh -c '
        set -eu
        name=$1-$2-$3
        case "$group" in
            waves|clock)
                name=$name-$4-$5
                lines=192
                client=challenge
                if test "$group" = clock; then client=clock; fi
                "$bin/$client" "$@" > "$out/$name" ;;
            reserved|development)
                name=$name-$4-$5-$6
                lines=4
                "$bin/vortex" "$@" > "$out/$name" ;;
            cube)
                lines=4
                if test "$3" = history; then lines=2; fi
                "$bin/cube" "$@" "$dir/fields" > "$out/$name" ;;
            paths|control|dye)
                lines=16
                "$bin/$group" "$@" > "$out/$name" ;;
        esac
        test "$(wc -l < "$out/$name")" -eq "$lines"
    ' _ < "$cases"
    cp "$header" "$dir/$group.tsv"
    tr ' ' '-' < "$cases" > "$dir/order"
    while IFS= read -r key; do
        cat "$out/$key" >> "$dir/$group.tsv"
    done < "$dir/order"
    mv "$dir/$group.tsv" "$dst/$group.tsv"
    wc -l "$dst/$group.tsv"
done
