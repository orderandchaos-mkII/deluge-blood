#!/bin/sh
# Reuse the fixed and moving studies' prepared inputs. Keep compilation
# and reference generation outside the timed jobs.
set -eu
export LC_ALL=C BLOOD_THREADS=12
test "$#" -eq 3 && test -d "$1/bin" && test -d "$2/src" && test ! -e "$3" || {
    echo 'Usage: sh replay/run.sh FIXED_STUDY MOVING_STUDY NEW_RESULTS' >&2
    exit 2
}
fixed=$(CDPATH='' cd "$1" && pwd)
moving=$(CDPATH='' cd "$2" && pwd)
here=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
verify() {
    if command -v sha256sum >/dev/null; then sha256sum -c "$1"; else shasum -a 256 -c "$1"; fi
}
(cd "$here" && verify replay/PLAN.sha256 && verify REPEAT.sha256 && verify motion/PLAN.sha256)
(cd "$fixed/frames" && verify "$here/FRAMES.sha256")
(cd "$moving/src" && verify "$here/motion/FRAMES.sha256")
for w in 240 640; do cmp "$fixed/pictures/quality-$w.tsv" "$here/results/quality-$w.tsv"; done
cmp "$fixed/pictures/references.tsv" "$here/results/references.tsv"
cmp "$moving/frames.tsv" "$here/motion/results/frames.tsv"
cmp "$moving/src/reference.tsv" "$here/motion/results/reference.tsv"
cmp "$moving/quality.tsv" "$here/motion/results/quality.tsv"
mkdir -p "$3"
out=$(CDPATH='' cd "$3" && pwd)

# Optional macOS measurements. Discard iostat's first row (since boot).
# Only keep aggregate CPU data and load averages, without disk statistics.
sample() {
    if test "${SAMPLE_CPU:-0}" != 1; then return; fi
    test "$(uname -s)" = Darwin || { echo 'SAMPLE_CPU=1 requires macOS iostat.' >&2; exit 1; }
    iostat -C -w 1 -c 6 | awk -v phase="$1" '
        BEGIN { OFS="\t" }
        $1 ~ /^[0-9]+[.][0-9]+$/ {
            if (rows++ == 0) next
            if (NF < 9 || $(NF-3) !~ /^[0-9]+$/) exit 1
            print phase,rows-1,$(NF-5),$(NF-4),$(NF-3),$(NF-2),$(NF-1),$NF
        }
        END { if (rows != 6) exit 1 }
    ' >> "$out/load.tsv"
}
if test "${SAMPLE_CPU:-0}" = 1; then
    printf 'phase\tsecond\tuser_pct\tsystem_pct\tidle_pct\tload_1m\tload_5m\tload_15m\n' > "$out/load.tsv"
fi
sample before
sh "$here/timing.sh" "$fixed/bin" "$fixed/frames" "$out/timing.tsv"
sample between
sh "$here/motion/time.sh" "$moving" "$out/aquarium"
sample after
cp "$out/aquarium/timing.tsv" "$out/moving.tsv"
sh "$here/report.sh" "$out/summary" replay "$out"
