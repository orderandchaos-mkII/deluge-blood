#!/bin/sh
# Run the extra resolutions once per method. Optionally record Darwin peak RSS.
set -eu
export LC_ALL=C
test "$#" -eq 3 && test ! -e "$3" || {
    echo 'Usage: sh research/vortex/refine.sh PRISTINE_BIN TRIAL_BIN NEW_DIRECTORY' >&2; exit 2
}
here=$(CDPATH='' cd "$(dirname "$0")" && pwd)
pristine=$(CDPATH='' cd "$1" && pwd)
trial=$(CDPATH='' cd "$2" && pwd)
test "$(cat "$pristine/variant")" = pristine && test "$(cat "$trial/variant")" = trial
sh "$here/inputs.sh" > /dev/null
jobs=${JOBS:-2}
case "$jobs" in *[!0-9]*|0*|'') exit 2 ;; esac
rss=${MEASURE_RSS:-0}
case "$rss" in 0) ;; 1) test "$(uname -s)" = Darwin ;; *) exit 2 ;; esac
mkdir "$3"
dst=$(CDPATH='' cd "$3" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
out=$(CDPATH='' cd "$work" && pwd)
export pristine trial out rss
xargs -n 6 -P "$jobs" /bin/sh -c '
    set -eu
    tag=$1-$2-$3
    bin=$trial
    if test "$3" = release; then bin=$pristine; fi
    if test "$rss" = 1; then
        /usr/bin/time -l "$bin/vortex" "$@" > "$out/$tag.tsv" 2> "$out/$tag.log"
    else
        "$bin/vortex" "$@" > "$out/$tag.tsv"
    fi
    test "$(wc -l < "$out/$tag.tsv")" -eq 4
    echo "Finished $tag"
' _ < "$here/cases/refinement"
cp "$here/cases/header" "$out/refinement.tsv"
if test "$rss" = 1; then printf 'n\tseed\tmethod\tpeak_rss_bytes\n' > "$out/rss.tsv"; fi
while read -r n seed method policy flow rate; do
    tag=$n-$seed-$method
    cat "$out/$tag.tsv" >> "$out/refinement.tsv"
    if test "$rss" = 1; then
        peak=$(awk '/maximum resident set size/ {sum+=$1; n++} END {if (n!=1 || sum<=0) exit 1; printf "%.0f",sum}' "$out/$tag.log")
        printf '%s\t%s\t%s\t%s\n' "$n" "$seed" "$method" "$peak" >> "$out/rss.tsv"
    fi
done < "$here/cases/refinement"
mv "$out/refinement.tsv" "$dst/"
if test "$rss" = 1; then mv "$out/rss.tsv" "$dst/"; fi
