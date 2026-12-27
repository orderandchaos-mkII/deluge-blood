#!/bin/sh
# Build and time the 24-second take. The optional WAV is a local input.
set -eu
[ "$#" -le 1 ] || { echo 'Usage: demos/elevator/render.sh [LOCAL.wav]' >&2; exit 2; }
audio=${1:-}
if [ -n "$audio" ]; then
    [ -f "$audio" ] || { echo 'Supply a local WAV file or omit it to render silently.' >&2; exit 1; }
    case "$audio" in /*) ;; *) audio=$PWD/$audio ;; esac
fi
cd "$(dirname "$0")/../.."
start=$(date +%s)
ffmpeg=${FFMPEG:-ffmpeg}
if ! command -v "$ffmpeg" >/dev/null 2>&1; then
    if [ -z "${FFMPEG:-}" ] && [ -x .work/bin/ffmpeg ]; then
        ffmpeg=.work/bin/ffmpeg
    else
        echo 'Install FFmpeg with libx264, or set FFMPEG to its path.' >&2
        exit 1
    fi
fi
if ! "$ffmpeg" -hide_banner -encoders 2>/dev/null | grep -q ' libx264 '; then
    echo 'This FFmpeg build needs the libx264 video encoder.' >&2
    exit 1
fi
if [ -n "$audio" ]; then
    "$ffmpeg" -nostdin -v error -xerror -protocol_whitelist file -f wav -i "$audio" -map 0:a:0 -f null -
fi
mkdir -p .work output
width=${WIDTH:-960}
samples=${SAMPLES:-6}
detail=${DETAIL:-2.14}
cell=${CELL_MM:-38}
ppm=${COAT_PPM:-315}
# Fail before the solve if these settings cannot make a 16:9 4:2:0 film.
for value in "$width" "$samples" "$cell" "$ppm"; do
    case "$value" in
        ''|*[!0-9]*) echo 'Expected integer WIDTH, SAMPLES, CELL_MM and COAT_PPM.' >&2; exit 2 ;;
    esac
done
if ! LC_ALL=C awk -v w="$width" -v n="$samples" -v d="$detail" -v h="$cell" -v p="$ppm" 'BEGIN {
    # The first sequence invocation parses SAMPLES as a u64 after the solve.
    # Use strings at the upper limit so floating point cannot round it up.
    sub(/^0+/, "", n)
    valid = length(n) > 0 && (length(n) < 20 || (length(n) == 20 && ("n" n) <= "n18446744073709551615"))
    exit !(w >= 32 && w <= 8192 && w % 32 == 0 && valid &&
        d ~ /^[0-9]+([.][0-9]+)?$/ && d >= 1 && d <= 8 &&
        h >= 12 && h <= 120 && p >= 32 && p <= 1080)
}'; then
    echo 'Use WIDTH divisible by 32 (32–8192), positive SAMPLES, DETAIL 1–8, CELL_MM 12–120 and COAT_PPM 32–1080.' >&2
    exit 2
fi
take=$(mktemp -d .work/elevator.XXXXXXXX)
bin=$take/elevator
frames=$take/frames
cache=$take/cache
echo "Take directory $take"
if [ ! -s demos/elevator/reference/01.png ]; then
    echo 'Using the geometric set. Place a clean lobby plate at demos/elevator/reference/01.png for projection.'
fi
tools/blood build elevator.main --opt 3 -o "$bin"
built=$(date +%s)
echo 'Simulating at 192 Hz and measuring lens contact'
"$bin" capture "$cache" "$cell" "$detail" > "$take/solve.log" || { tail -2 "$take/solve.log" >&2; exit 1; }
count=$(awk -F, 'END {print $1}' "$cache/measurements.csv")
solved=$(date +%s)
echo "Captured $count samples in $((solved-built)) s. Depositing spray."
"$bin" coat "$cache" "$count" "$ppm" > "$take/coat.log"
coated=$(date +%s)
echo "Deposition finished in $((coated-solved)) s. Tracing at width $width, $samples samples per pixel and 24 fps."
for first in 36 96 156 216 276 336 396 456 516; do
    last=$((first+60))
    "$bin" sequence "$cache" "$frames" "$first" "$last" "$width" "$samples" "$detail" >> "$take/render.log"
    echo "Through $last/576 exposures. $(($(date +%s)-start)) s elapsed."
done
rendered=$(date +%s)
demos/elevator/assemble.sh "$take" "$audio"
cp "$cache/measurements.csv" "$cache/deposition.csv" "$cache/guard.csv" "$cache/timeline.csv" "$cache/cue.txt" "$take/"
end=$(date +%s)
printf 'build_s,solve_cue_s,coat_s,render_s,encode_check_s,total_s\n%d,%d,%d,%d,%d,%d\n' \
    "$((built-start))" "$((solved-built))" "$((coated-solved))" "$((rendered-coated))" \
    "$((end-rendered))" "$((end-start))" > "$take/timing.csv"
echo "Verified ${OUTPUT:-output/Deluge.mp4} in $((end-start)) s. Measurements in $take"
if [ "${KEEP_CACHE:-0}" != 1 ]; then
    # Remove only scratch data created by this invocation after a successful decode.
    rm -r "$cache" "$frames"
fi
