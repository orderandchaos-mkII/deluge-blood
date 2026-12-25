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
echo 'Simulating 176 samples at 192 Hz'
"$bin" simulate "$cache" 38 176 > "$take/solve.log"
solved=$(date +%s)
echo "Solve finished in $((solved-built)) s. Depositing spray and measuring contact."
"$bin" coat "$cache" 176 315 > "$take/coat.log"
"$bin" cue "$cache" 176 2.14
coated=$(date +%s)
echo "Calibration and deposition finished in $((coated-solved)) s. Tracing at width $width, $samples samples per pixel and 24 fps."
for first in 36 96 156 216 276 336 396 456 516; do
    last=$((first+60))
    "$bin" sequence "$cache" "$frames" "$first" "$last" "$width" "$samples" "$detail" >> "$take/render.log"
    echo "Through $last/576 exposures. $(($(date +%s)-start)) s elapsed."
done
rendered=$(date +%s)
demos/elevator/assemble.sh "$take" "$audio"
cp "$cache/measurements.csv" "$cache/deposition.csv" "$cache/guard.csv" "$cache/timeline.csv" "$cache/cue.txt" "$take/"
end=$(date +%s)
printf 'build_s,solve_s,coat_cue_s,render_s,encode_check_s,total_s\n%d,%d,%d,%d,%d,%d\n' \
    "$((built-start))" "$((solved-built))" "$((coated-solved))" "$((rendered-coated))" \
    "$((end-rendered))" "$((end-start))" > "$take/timing.csv"
echo "Verified output/Deluge.mp4 in $((end-start)) s. Measurements in $take"
if [ "${KEEP_CACHE:-0}" != 1 ]; then
    # Remove only scratch data created by this invocation after a successful decode.
    rm -r "$cache" "$frames"
fi
